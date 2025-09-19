//
//  WeatherService.swift
//  Travo
//
//  Created on 2025
//

import Foundation
import CoreLocation
import Combine

// MARK: - Weather Models
struct Weather: Codable {
    let temperature: Double
    let feelsLike: Double
    let tempMin: Double
    let tempMax: Double
    let humidity: Int
    let description: String
    let icon: String
    let windSpeed: Double
    let cloudiness: Int
    let date: Date
    let location: String
}

struct WeatherForecast {
    let current: Weather
    let daily: [Weather]
    let hourly: [Weather]
}

// MARK: - Weather Service
class WeatherService: ObservableObject {
    @Published var currentWeather: Weather?
    @Published var forecast: [Weather] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Note: In production, store this securely
    private let apiKey = "YOUR_OPENWEATHERMAP_API_KEY"
    private let baseURL = "https://api.openweathermap.org/data/2.5"
    
    // MARK: - Fetch Weather
    func fetchWeather(for coordinate: CLLocationCoordinate2D) async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        let urlString = "\(baseURL)/weather?lat=\(coordinate.latitude)&lon=\(coordinate.longitude)&appid=\(apiKey)&units=metric"
        
        guard let url = URL(string: urlString) else {
            await MainActor.run {
                errorMessage = "Invalid URL"
                isLoading = false
            }
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(WeatherResponse.self, from: data)
            
            let weather = Weather(
                temperature: response.main.temp,
                feelsLike: response.main.feels_like,
                tempMin: response.main.temp_min,
                tempMax: response.main.temp_max,
                humidity: response.main.humidity,
                description: response.weather.first?.description ?? "",
                icon: response.weather.first?.icon ?? "",
                windSpeed: response.wind.speed,
                cloudiness: response.clouds.all,
                date: Date(),
                location: response.name
            )
            
            await MainActor.run {
                self.currentWeather = weather
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = "Failed to fetch weather: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }
    
    func fetchForecast(for coordinate: CLLocationCoordinate2D, days: Int = 7) async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        let urlString = "\(baseURL)/forecast?lat=\(coordinate.latitude)&lon=\(coordinate.longitude)&appid=\(apiKey)&units=metric&cnt=\(days * 8)"
        
        guard let url = URL(string: urlString) else {
            await MainActor.run {
                errorMessage = "Invalid URL"
                isLoading = false
            }
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(ForecastResponse.self, from: data)
            
            let forecasts = response.list.map { item in
                Weather(
                    temperature: item.main.temp,
                    feelsLike: item.main.feels_like,
                    tempMin: item.main.temp_min,
                    tempMax: item.main.temp_max,
                    humidity: item.main.humidity,
                    description: item.weather.first?.description ?? "",
                    icon: item.weather.first?.icon ?? "",
                    windSpeed: item.wind.speed,
                    cloudiness: item.clouds.all,
                    date: Date(timeIntervalSince1970: TimeInterval(item.dt)),
                    location: response.city.name
                )
            }
            
            await MainActor.run {
                self.forecast = forecasts
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = "Failed to fetch forecast: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Mock Data (for development)
    func loadMockWeather() {
        currentWeather = Weather(
            temperature: 22,
            feelsLike: 20,
            tempMin: 18,
            tempMax: 25,
            humidity: 65,
            description: "Partly cloudy",
            icon: "02d",
            windSpeed: 5.5,
            cloudiness: 40,
            date: Date(),
            location: "Tokyo"
        )
        
        forecast = [
            Weather(
                temperature: 23,
                feelsLike: 21,
                tempMin: 19,
                tempMax: 26,
                humidity: 60,
                description: "Clear",
                icon: "01d",
                windSpeed: 4.2,
                cloudiness: 10,
                date: Date().addingTimeInterval(86400),
                location: "Tokyo"
            ),
            Weather(
                temperature: 20,
                feelsLike: 18,
                tempMin: 17,
                tempMax: 22,
                humidity: 70,
                description: "Light rain",
                icon: "10d",
                windSpeed: 6.8,
                cloudiness: 80,
                date: Date().addingTimeInterval(172800),
                location: "Tokyo"
            )
        ]
    }
}

// MARK: - API Response Models
private struct WeatherResponse: Codable {
    let coord: Coordinates
    let weather: [WeatherInfo]
    let main: MainInfo
    let wind: WindInfo
    let clouds: CloudInfo
    let name: String
    
    struct Coordinates: Codable {
        let lat: Double
        let lon: Double
    }
    
    struct WeatherInfo: Codable {
        let id: Int
        let main: String
        let description: String
        let icon: String
    }
    
    struct MainInfo: Codable {
        let temp: Double
        let feels_like: Double
        let temp_min: Double
        let temp_max: Double
        let humidity: Int
    }
    
    struct WindInfo: Codable {
        let speed: Double
        let deg: Int?
    }
    
    struct CloudInfo: Codable {
        let all: Int
    }
}

private struct ForecastResponse: Codable {
    let list: [ForecastItem]
    let city: City
    
    struct ForecastItem: Codable {
        let dt: Int
        let main: WeatherResponse.MainInfo
        let weather: [WeatherResponse.WeatherInfo]
        let wind: WeatherResponse.WindInfo
        let clouds: WeatherResponse.CloudInfo
    }
    
    struct City: Codable {
        let name: String
        let coord: WeatherResponse.Coordinates
    }
}

// MARK: - Weather Icon Mapping
extension Weather {
    var weatherIcon: String {
        switch icon {
        case "01d": return "sun.max.fill"
        case "01n": return "moon.fill"
        case "02d": return "cloud.sun.fill"
        case "02n": return "cloud.moon.fill"
        case "03d", "03n": return "cloud.fill"
        case "04d", "04n": return "smoke.fill"
        case "09d", "09n": return "cloud.drizzle.fill"
        case "10d": return "cloud.sun.rain.fill"
        case "10n": return "cloud.moon.rain.fill"
        case "11d", "11n": return "cloud.bolt.fill"
        case "13d", "13n": return "snow"
        case "50d", "50n": return "cloud.fog.fill"
        default: return "questionmark.circle"
        }
    }
    
    var formattedTemperature: String {
        "\(Int(temperature))°"
    }
    
    var temperatureRange: String {
        "\(Int(tempMin))° - \(Int(tempMax))°"
    }
}
