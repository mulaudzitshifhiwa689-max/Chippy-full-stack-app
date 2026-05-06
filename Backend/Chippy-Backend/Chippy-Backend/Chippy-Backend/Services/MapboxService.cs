using Chippy_Backend.DTOs.Address;
using Chippy_Backend.DTOs.Delivery;
using Microsoft.Extensions.Configuration;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Chippy_Backend.Services
{
    public interface IMapboxService
    {
        Task<Chippy_Backend.DTOs.Address.AddressValidationResponse> ValidateAddressAsync(string address);
        Task<AddressSuggestionResponse> GetAddressSuggestionsAsync(string query);
        Task<RouteResponse> GetRouteAsync(decimal startLat, decimal startLng, decimal endLat, decimal endLng);
    }

    public class MapboxService : IMapboxService
    {
        private readonly IConfiguration _configuration;
        private readonly ILogger<MapboxService> _logger;
        private readonly HttpClient _httpClient;

        public MapboxService(IConfiguration configuration, ILogger<MapboxService> logger, HttpClient httpClient)
        {
            _configuration = configuration;
            _logger = logger;
            _httpClient = httpClient;
        }

        public async Task<Chippy_Backend.DTOs.Address.AddressValidationResponse> ValidateAddressAsync(string address)
        {
            try
            {
                var accessToken = _configuration["Mapbox:AccessToken"];
                if (string.IsNullOrEmpty(accessToken))
                {
                    return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                    {
                        IsValid = false,
                        ErrorMessage = "Mapbox access token not configured"
                    };
                }

                // First try exact match
                var exactResult = await TryGeocodeAddress(address, accessToken, 1);
                if (exactResult.IsValid)
                {
                    return exactResult;
                }

                // If no exact match, get suggestions
                var suggestions = await GetAddressSuggestionsAsync(address);
                
                return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                {
                    IsValid = false,
                    ErrorMessage = suggestions.Suggestions?.Any() == true 
                        ? "Address not found. Please select from suggestions below." 
                        : suggestions.Message ?? "Address not found and no suggestions available.",
                    Suggestions = suggestions.Suggestions ?? new List<AddressSuggestion>()
                };
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error validating address: {address}");
                return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                {
                    IsValid = false,
                    ErrorMessage = "An error occurred while validating the address"
                };
            }
        }

        public async Task<AddressSuggestionResponse> GetAddressSuggestionsAsync(string query)
        {
            try
            {
                var apiKey = _configuration["HereMaps:ApiKey"];
                var baseUrl = _configuration["HereMaps:GeocodeBaseUrl"];
                
                if (string.IsNullOrEmpty(apiKey))
                {
                    _logger.LogError("HERE Maps API key not configured");
                    return new AddressSuggestionResponse
                    {
                        Suggestions = new List<AddressSuggestion>(),
                        Message = "HERE Maps API key not configured"
                    };
                }

                var encodedQuery = Uri.EscapeDataString(query);
                var url = $"{baseUrl}/geocode?q={encodedQuery}&apikey={apiKey}&limit=5";

                var response = await _httpClient.GetAsync(url);
                var content = await response.Content.ReadAsStringAsync();

                if (!response.IsSuccessStatusCode)
                {
                    _logger.LogError($"HERE Maps geocoding error: {response.StatusCode} - {content}");
                    return new AddressSuggestionResponse
                    {
                        Suggestions = new List<AddressSuggestion>(),
                        Message = $"Failed to get suggestions: {response.StatusCode} - {content}"
                    };
                }

                var geocodingResponse = JsonSerializer.Deserialize<HereMapsGeocodingResponse>(content, new JsonSerializerOptions
                {
                    PropertyNameCaseInsensitive = true
                });
                
                if (geocodingResponse?.Items?.Length > 0)
                {
                    var suggestions = geocodingResponse.Items.Select(item => 
                        ParseHereMapsFeature(item)).ToList();

                    return new AddressSuggestionResponse
                    {
                        Suggestions = suggestions,
                        HasExactMatch = suggestions.Any(s => s.Relevance == "high"),
                        Message = suggestions.Any() ? "Found matching addresses" : "No matching addresses found"
                    };
                }

                _logger.LogWarning($"No items found in HERE Maps response for query: {query}");
                return new AddressSuggestionResponse
                {
                    Suggestions = new List<AddressSuggestion>(),
                    Message = "No matching addresses found in HERE Maps response"
                };
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error getting address suggestions for: {query}");
                return new AddressSuggestionResponse
                {
                    Suggestions = new List<AddressSuggestion>(),
                    Message = $"An error occurred while getting suggestions: {ex.Message}"
                };
            }
        }

        private async Task<Chippy_Backend.DTOs.Address.AddressValidationResponse> TryGeocodeAddress(string address, string accessToken, int limit = 1)
        {
            try
            {
                var encodedAddress = Uri.EscapeDataString(address);
                var url = $"https://api.mapbox.com/geocoding/v5/mapbox.places/{encodedAddress}.json?access_token={accessToken}&country=ZA&limit={limit}";

                var response = await _httpClient.GetAsync(url);
                var content = await response.Content.ReadAsStringAsync();

                if (!response.IsSuccessStatusCode)
                {
                    _logger.LogError($"Mapbox geocoding error: {response.StatusCode} - {content}");
                    return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                    {
                        IsValid = false,
                        ErrorMessage = $"Failed to validate address: {response.StatusCode}"
                    };
                }

                var geocodingResponse = JsonSerializer.Deserialize<MapboxGeocodingResponse>(content);
                
                if (geocodingResponse?.Features?.Length > 0)
                {
                    var feature = geocodingResponse.Features[0];
                    var coordinates = feature.Geometry.Coordinates;

                    return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                    {
                        IsValid = true,
                        FormattedAddress = feature.PlaceName,
                        Latitude = (decimal)coordinates[1], // Latitude
                        Longitude = (decimal)coordinates[0] // Longitude
                    };
                }

                return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                {
                    IsValid = false,
                    ErrorMessage = "Address not found"
                };
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error in TryGeocodeAddress for: {address}");
                return new Chippy_Backend.DTOs.Address.AddressValidationResponse
                {
                    IsValid = false,
                    ErrorMessage = "Error during geocoding"
                };
            }
        }

        private AddressSuggestion ParseHereMapsFeature(HereMapsItem item)
        {
            var position = item.Position;
            var address = item.Address;
            
            if (position == null || address == null)
            {
                return new AddressSuggestion
                {
                    FormattedAddress = item.Title ?? "Unknown Address",
                    Latitude = 0,
                    Longitude = 0,
                    PlaceType = "address",
                    Relevance = "low",
                    Country = "South Africa"
                };
            }

            return new AddressSuggestion
            {
                FormattedAddress = item.Title ?? "Unknown Address",
                Latitude = (decimal)position.Lat,
                Longitude = (decimal)position.Lng,
                PlaceType = DetermineHereMapsPlaceType(item),
                Relevance = DetermineHereMapsRelevance(item),
                StreetNumber = address.HouseNumber,
                StreetName = address.Street,
                Suburb = address.Subdistrict,
                City = address.City,
                Province = address.State,
                PostalCode = address.PostalCode,
                Country = address.CountryName ?? "South Africa"
            };
        }

        private string DetermineHereMapsPlaceType(HereMapsItem item)
        {
            var resultType = item.ResultType;
            return resultType switch
            {
                "houseNumber" => "address",
                "street" => "street",
                "locality" => "place",
                "administrativeArea" => "region",
                _ => "address"
            };
        }

        private string DetermineHereMapsRelevance(HereMapsItem item)
        {
            var scoring = item.Scoring;
            if (scoring?.QueryScore >= 0.9)
                return "high";
            if (scoring?.QueryScore >= 0.7)
                return "medium";
            return "low";
        }

        private string DetermineRelevance(MapboxFeature feature)
        {
            // Determine relevance based on place type and relevance score
            var placeTypes = feature.PlaceType ?? new string[0];
            var relevanceScore = feature.Relevance;
            
            // High relevance for exact matches or high relevance scores
            if (relevanceScore >= 0.9 || placeTypes.Contains("address"))
                return "high";
            
            // Medium relevance for places and POIs with good scores
            if (relevanceScore >= 0.7 || placeTypes.Contains("poi") || placeTypes.Contains("place"))
                return "medium";
            
            // Low relevance for everything else
            return "low";
        }

        public async Task<RouteResponse> GetRouteAsync(decimal startLat, decimal startLng, decimal endLat, decimal endLng)
        {
            try
            {
                var apiKey = _configuration["HereMaps:ApiKey"];
                if (string.IsNullOrEmpty(apiKey))
                {
                    throw new InvalidOperationException("HERE Maps API key not configured");
                }

                var baseUrl = _configuration["HereMaps:BaseUrl"];
                var url = $"{baseUrl}/routes?" +
                    $"origin={startLat.ToString(System.Globalization.CultureInfo.InvariantCulture)},{startLng.ToString(System.Globalization.CultureInfo.InvariantCulture)}&" +
                    $"destination={endLat.ToString(System.Globalization.CultureInfo.InvariantCulture)},{endLng.ToString(System.Globalization.CultureInfo.InvariantCulture)}&" +
                    $"transportMode=car&" +
                    $"return=polyline,summary&" +
                    $"apikey={apiKey}";

                _logger.LogInformation($"Getting HERE Maps route from ({startLat}, {startLng}) to ({endLat}, {endLng})");
                _logger.LogInformation($"HERE Maps API URL: {url}");

                var response = await _httpClient.GetAsync(url);
                var content = await response.Content.ReadAsStringAsync();

                if (!response.IsSuccessStatusCode)
                {
                    _logger.LogError($"HERE Maps routing error: {response.StatusCode} - {content}");
                    throw new InvalidOperationException($"Failed to get route: {response.StatusCode} - {content}");
                }

                _logger.LogInformation($"HERE Maps API response: {content}");
                
                // Parse the response using JSON DOM to handle dynamic structure
                var responseObj = JsonSerializer.Deserialize<JsonElement>(content);
                
                // Log the entire response structure for debugging
                _logger.LogInformation($"Parsed response structure: {responseObj}");
                
                // Check for errors in response (successful HTTP but API error)
                if (responseObj.TryGetProperty("error", out var errorEl))
                {
                    var errorMessage = errorEl.TryGetProperty("message", out var messageEl) ? messageEl.GetString() : "Unknown error";
                    _logger.LogError($"HERE Maps API returned error: {errorMessage}");
                    throw new InvalidOperationException($"HERE Maps API error: {errorMessage}");
                }
                
                // Check if routes exist
                if (!responseObj.TryGetProperty("routes", out var routesArray) || routesArray.GetArrayLength() == 0)
                {
                    _logger.LogError($"No routes found in HERE Maps response. Response: {content}");
                    throw new InvalidOperationException("No routes found");
                }
                
                _logger.LogInformation($"Found {routesArray.GetArrayLength()} routes");
                
                // Parse route data directly from JSON response using DOM parsing
                var firstRoute = routesArray[0];
                _logger.LogInformation($"Route structure: {firstRoute}");
                
                // Summary is inside sections[0] in HERE Maps v8 API
                var sectionsArray = firstRoute.GetProperty("sections");
                if (sectionsArray.GetArrayLength() == 0)
                {
                    _logger.LogError("No sections found in route");
                    throw new InvalidOperationException("No route sections found");
                }
                
                var firstSection = sectionsArray[0];
                _logger.LogInformation($"First section: {firstSection}");
                
                var summary = firstSection.GetProperty("summary");
                _logger.LogInformation($"Summary structure: {summary}");
                
                // Log all properties in the summary for debugging
                _logger.LogInformation($"Summary has properties: {string.Join(", ", summary.EnumerateObject().Select(p => p.Name + "=" + p.Value))}");
                
                // Extract distance and duration from HERE maps v8 response
                // HERE Maps v8 uses "length" in meters and "duration" in seconds
                var distance = 0;
                var duration = 0;
                
                if (summary.TryGetProperty("length", out var lengthEl))
                {
                    distance = lengthEl.GetInt32();
                    _logger.LogInformation($"Found length field: {distance}m");
                }
                
                if (summary.TryGetProperty("duration", out var durationEl))
                {
                    duration = durationEl.GetInt32();
                    _logger.LogInformation($"Found duration field: {duration}s");
                }
                
                // If length/duration not found, try alternative field names
                if (distance == 0 || duration == 0)
                {
                    _logger.LogInformation("Primary fields not found, checking alternative field names...");
                    
                    var allFields = new[] { 
                        "length", "distance", "totalLength", "totalDistance", "baseLength",
                        "duration", "baseDuration", "travelTime", "totalTime", "totalDuration" 
                    };
                    
                    foreach (var field in allFields)
                    {
                        if (summary.TryGetProperty(field, out var fieldEl))
                        {
                            var value = fieldEl.GetInt32();
                            _logger.LogInformation($"Found field '{field}': {value}");
                            
                            if (field.Contains("length") || field.Contains("distance"))
                            {
                                distance = value;
                            }
                            if (field.Contains("duration") || field.Contains("time"))
                            {
                                duration = value;
                            }
                        }
                    }
                }
                
                _logger.LogInformation($"Final route values: Distance={distance}m, Duration={duration}s");
                
                // Get route geometry from the first section
                var geometry = "";
                if (firstSection.TryGetProperty("polyline", out var polylineEl))
                {
                    geometry = polylineEl.GetString() ?? "";
                    _logger.LogInformation($"Route geometry found, length: {geometry.Length}");
                }

                var routeResponse = new RouteResponse
                {
                    DistanceKm = (decimal)(distance / 1000.0), // Convert meters to km
                    DurationMinutes = (int)Math.Round(duration / 60.0), // Convert seconds to minutes
                    RouteGeometry = geometry,
                    Steps = new List<RouteStep>() // HERE Maps doesn't provide turn-by-turn in this basic call
                };
                
                _logger.LogInformation($"Route calculation successful: {routeResponse.DistanceKm:F2}km, {routeResponse.DurationMinutes}min");
                return routeResponse;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, $"Error getting route from ({startLat}, {startLng}) to ({endLat}, {endLng})");
                throw;
            }
        }
    }

    // Mapbox API Response Models
    public class MapboxGeocodingResponse
    {
        public string Type { get; set; } = string.Empty;
        public string[] Query { get; set; } = Array.Empty<string>();
        public MapboxFeature[] Features { get; set; } = Array.Empty<MapboxFeature>();
        public string Attribution { get; set; } = string.Empty;
    }

    public class MapboxFeature
    {
        public string Id { get; set; } = string.Empty;
        public string Type { get; set; } = string.Empty;
        [JsonPropertyName("place_type")]
        public string[] PlaceType { get; set; } = Array.Empty<string>();
        public double Relevance { get; set; }
        public MapboxProperties Properties { get; set; } = new MapboxProperties();
        public string Text { get; set; } = string.Empty;
        [JsonPropertyName("place_name")]
        public string PlaceName { get; set; } = string.Empty;
        public double[] Bbox { get; set; } = Array.Empty<double>();
        public double[] Center { get; set; } = Array.Empty<double>();
        public MapboxGeometry Geometry { get; set; } = new MapboxGeometry();
        public MapboxContextItem[] Context { get; set; } = Array.Empty<MapboxContextItem>();
    }

    public class MapboxProperties
    {
        [JsonPropertyName("mapbox_id")]
        public string MapboxId { get; set; } = string.Empty;
        public string Wikidata { get; set; } = string.Empty;
        public string Accuracy { get; set; } = string.Empty;
        [JsonPropertyName("override:postcode")]
        public string OverridePostcode { get; set; } = string.Empty;
    }

    public class MapboxGeometry
    {
        public string Type { get; set; } = string.Empty;
        public double[] Coordinates { get; set; } = Array.Empty<double>();
    }

    public class MapboxContextItem
    {
        public string Id { get; set; } = string.Empty;
        [JsonPropertyName("mapbox_id")]
        public string MapboxId { get; set; } = string.Empty;
        public string Wikidata { get; set; } = string.Empty;
        [JsonPropertyName("short_code")]
        public string ShortCode { get; set; } = string.Empty;
        public string Text { get; set; } = string.Empty;
    }

    // HERE Maps API Response Models
    public class HereMapsGeocodingResponse
    {
        public HereMapsItem[] Items { get; set; } = Array.Empty<HereMapsItem>();
    }

    public class HereMapsItem
    {
        public string Title { get; set; } = string.Empty;
        public string Id { get; set; } = string.Empty;
        public string ResultType { get; set; } = string.Empty;
        public HereMapsPosition? Position { get; set; }
        public HereMapsAddress? Address { get; set; }
        public HereMapsScoring? Scoring { get; set; }
    }

    public class HereMapsPosition
    {
        public double Lat { get; set; }
        public double Lng { get; set; }
    }

    public class HereMapsAddress
    {
        public string Label { get; set; } = string.Empty;
        public string CountryCode { get; set; } = string.Empty;
        public string CountryName { get; set; } = string.Empty;
        public string State { get; set; } = string.Empty;
        public string County { get; set; } = string.Empty;
        public string City { get; set; } = string.Empty;
        public string District { get; set; } = string.Empty;
        public string Subdistrict { get; set; } = string.Empty;
        public string Street { get; set; } = string.Empty;
        public string HouseNumber { get; set; } = string.Empty;
        public string PostalCode { get; set; } = string.Empty;
    }

    public class HereMapsScoring
    {
        public double QueryScore { get; set; }
        public JsonElement FieldScore { get; set; }
    }

    public class MapboxRoutingResponse
    {
        public MapboxRoute[] Routes { get; set; } = Array.Empty<MapboxRoute>();
    }

    public class MapboxRoute
    {
        public double Distance { get; set; }
        public double Duration { get; set; }
        public object Geometry { get; set; } = new object();
        public MapboxLeg[] Legs { get; set; } = Array.Empty<MapboxLeg>();
    }

    public class MapboxLeg
    {
        public MapboxStep[] Steps { get; set; } = Array.Empty<MapboxStep>();
    }

    public class MapboxStep
    {
        public double Distance { get; set; }
        public double Duration { get; set; }
        public MapboxManeuver Maneuver { get; set; } = new MapboxManeuver();
    }

    public class MapboxManeuver
    {
        public string Instruction { get; set; } = string.Empty;
        public string Type { get; set; } = string.Empty;
    }

    // HERE Maps API Response Models (for routing v8)
    public class HereMapsV8Response
    {
        public HereMapsV8Route[] Routes { get; set; } = Array.Empty<HereMapsV8Route>();
    }

    public class HereMapsV8Route
    {
        public HereMapsV8Summary Summary { get; set; } = new HereMapsV8Summary();
        public HereMapsV8Section[]? Sections { get; set; }
    }

    public class HereMapsV8Summary
    {
        public int Distance { get; set; }  // Changed from Length
        public int Duration { get; set; }  // Changed from BaseDuration
        public int TravelTime { get; set; } // Alternative field name
    }

    public class HereMapsV8Section
    {
        public object? Polyline { get; set; }
        public HereMapsV8Polyline? Geometry { get; set; }
    }

    public class HereMapsV8Polyline
    {
        public object? Encoded { get; set; }
    }
}
