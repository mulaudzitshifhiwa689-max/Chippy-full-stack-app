# Chippy Food Delivery App

A comprehensive full-stack food delivery application built with .NET 8 Web API backend and Flutter frontend. Chippy is a modern food delivery platform that connects customers with local restaurants, featuring real-time order tracking, driver management, and seamless payment integration.

## 🚀 Features

### Customer Features
- **Browse Menu**: Explore restaurants and menu items with categories
- **Cart Management**: Add/remove items, adjust quantities
- **Order Placement**: Place orders with delivery address and instructions
- **Real-time Tracking**: Live order status updates via SignalR
- **Payment Options**: Card and Cash on Delivery
- **Order History**: View past orders and reorder favorites
- **Profile Management**: Update personal information and profile photo
- **Reviews & Ratings**: Rate and review delivered orders
- **Saved Orders**: Quick reorder from favorite combinations

### Driver Features
- **Order Management**: View available orders and accept deliveries
- **Real-time Navigation**: Integrated Mapbox for route optimization
- **Delivery Tracking**: Update order status and location in real-time
- **Earnings Dashboard**: Track delivery earnings and statistics
- **Profile Management**: Manage driver profile and verification
- **Photo Verification**: Capture delivery confirmation photos

### Chef/Restaurant Features
- **Order Management**: View and manage incoming orders
- **Order Status Updates**: Update preparation status in real-time
- **Menu Management**: Add, edit, and remove menu items
- **Category Management**: Organize menu items by categories

### Admin Features
- **User Management**: Manage customers, drivers, and chefs
- **Order Analytics**: Comprehensive order statistics and insights
- **Revenue Tracking**: Monitor platform revenue and driver earnings
- **System Configuration**: Manage app settings and configurations
- **Content Management**: Manage menu categories and items

## 🏗️ Architecture

### Backend (.NET 8 Web API)
- **Framework**: ASP.NET Core 8.0
- **Authentication**: JWT Bearer Token Authentication
- **Database**: SQL Server with Entity Framework Core
- **Real-time Communication**: SignalR for live updates
- **API Documentation**: Swagger/OpenAPI 3.0
- **Architecture Pattern**: Clean Architecture with Controllers, Services, and Repositories

### Frontend (Flutter)
- **Framework**: Flutter 3.9.2+
- **State Management**: Provider pattern
- **Navigation**: Material Design navigation
- **Local Storage**: SharedPreferences for user sessions
- **Networking**: HTTP client for API communication
- **Real-time Updates**: Socket.IO for SignalR integration

## 📁 Project Structure

```
Chippy food delivery app/
├── Backend/
│   └── Chippy-Backend/
│       └── Chippy-Backend/
│           └── Chippy-Backend/
│               ├── Controllers/          # API Controllers
│               │   ├── AdminController.cs
│               │   ├── AuthController.cs
│               │   ├── CustomerController.cs
│               │   ├── DriverController.cs
│               │   ├── ChefController.cs
│               │   └── ...
│               ├── Models/               # Database Models
│               │   ├── ApplicationUser.cs
│               │   ├── Order.cs
│               │   ├── MenuItem.cs
│               │   └── ...
│               ├── DTOs/                 # Data Transfer Objects
│               ├── Services/             # Business Logic Services
│               │   ├── DriverAssignmentService.cs
│               │   ├── MapboxService.cs
│               │   ├── SmsService.cs
│               │   └── PushNotificationService.cs
│               ├── Hubs/                 # SignalR Hubs
│               ├── Data/                 # Database Context
│               ├── Utils/                # Utility Classes
│               └── Program.cs            # Application Entry Point
└── Frontend/
    └── CHIPPY-FRONTEND/
        └── chippy/
            ├── lib/
            │   ├── screens/             # UI Screens
            │   ├── models/               # Data Models
            │   ├── providers/            # State Management
            │   ├── services/            # API Services
            │   ├── widgets/              # Custom Widgets
            │   └── constants/            # App Constants
            ├── assets/                   # Images and Icons
            ├── android/                  # Android Configuration
            ├── ios/                      # iOS Configuration
            └── pubspec.yaml              # Dependencies
```

## 🛠️ Technologies Used

### Backend
- **.NET 8.0** - Modern web framework
- **ASP.NET Core Identity** - User authentication and authorization
- **Entity Framework Core** - ORM for database operations
- **SQL Server** - Primary database
- **SignalR** - Real-time communication
- **JWT Authentication** - Secure token-based authentication
- **Swagger** - API documentation
- **Mapbox API** - Geolocation and routing services
- **Twilio API** - SMS notifications
- **Firebase Cloud Messaging** - Push notifications

### Frontend
- **Flutter 3.9.2+** - Cross-platform UI framework
- **Dart** - Programming language
- **Provider** - State management
- **HTTP** - Network requests
- **Shared Preferences** - Local storage
- **Socket.IO Client** - Real-time communication
- **Image Picker** - Camera and gallery access
- **Geolocator** - GPS location services
- **Cached Network Image** - Efficient image loading
- **Font Awesome** - Icon library

## 📋 Prerequisites

### Backend Prerequisites
- .NET 8.0 SDK
- SQL Server 2019 or later
- Visual Studio 2022 or VS Code
- Git

### Frontend Prerequisites
- Flutter SDK 3.9.2 or later
- Dart SDK
- Android Studio (for Android development)
- Xcode (for iOS development - macOS only)
- Git

## 🚀 Getting Started

### Backend Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd "Chippy food delivery app/Backend/Chippy-Backend/Chippy-Backend/Chippy-Backend"
   ```

2. **Configure Database**
   - Update connection string in `appsettings.json`
   - Ensure SQL Server is running and accessible

3. **Configure JWT Settings**
   - Update `Jwt:Key` in `appsettings.json` with a secure secret key
   - Configure issuer and audience as needed

4. **Install Dependencies**
   ```bash
   dotnet restore
   ```

5. **Run Database Migrations**
   ```bash
   dotnet ef database update
   ```

6. **Start the Application**
   ```bash
   dotnet run
   ```

7. **Access API Documentation**
   - Swagger UI: `https://localhost:7123/swagger`
   - API will be available at: `https://localhost:7123`

### Frontend Setup

1. **Navigate to Flutter Project**
   ```bash
   cd "Chippy food delivery app/Frontend/CHIPPY-FRONTEND/chippy"
   ```

2. **Install Dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Environment**
   - Update API base URL in `lib/constants/app_constants.dart`
   - Configure Mapbox API key if needed

4. **Run the Application**
   ```bash
   # For development
   flutter run

   # For specific platform
   flutter run -d android
   flutter run -d ios
   flutter run -d chrome
   ```

## 🔧 Configuration

### Backend Configuration

#### Database Connection
Update `appsettings.json`:
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=YOUR_SERVER;Database=CHIPPYBD;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true"
  }
}
```

#### JWT Configuration
```json
{
  "Jwt": {
    "Key": "your-super-secret-jwt-key-here",
    "Issuer": "ChippysCorner",
    "Audience": "ChippysCornerAudience",
    "ExpireMinutes": 60
  }
}
```

#### External Services
Configure API keys for:
- Mapbox (geolocation and routing)
- Twilio (SMS notifications)
- Firebase (push notifications)

### Frontend Configuration

#### API Base URL
Update `lib/constants/app_constants.dart`:
```dart
class ApiConstants {
  static const String baseUrl = 'https://your-backend-url.com';
}
```

#### Mapbox Configuration
Add Mapbox access token in appropriate service files.

## 📱 User Roles and Permissions

### Customer
- Browse menu and place orders
- Track order status
- Manage profile and payment methods
- Leave reviews and ratings

### Delivery Driver
- Accept and manage deliveries
- Update order status and location
- View earnings and statistics
- Manage profile and verification

### Chef
- View and manage restaurant orders
- Update food preparation status
- Manage menu items (if authorized)

### Administrator
- Full system access
- User management
- Analytics and reporting
- System configuration

## 🔐 Authentication & Security

### JWT Authentication
- Token-based authentication for all API endpoints
- Role-based authorization
- Token expiration and refresh

### Security Features
- Password hashing with ASP.NET Core Identity
- Input validation and sanitization
- CORS configuration for cross-origin requests
- Secure API endpoints with [Authorize] attributes

## 📊 API Endpoints

### Authentication
- `POST /api/auth/register` - User registration
- `POST /api/auth/login` - User login
- `POST /api/auth/refresh-token` - Refresh JWT token

### Customer
- `GET /api/customer/menu` - Get menu items
- `POST /api/customer/create-order` - Create new order
- `GET /api/customer/orders` - Get customer orders
- `POST /api/customer/review` - Submit review

### Driver
- `GET /api/driver/available-orders` - Get available orders
- `POST /api/driver/accept-order` - Accept delivery
- `PUT /api/driver/update-location` - Update driver location

### Admin
- `GET /api/admin/analytics` - Get system analytics
- `GET /api/admin/users` - Get all users
- `PUT /api/admin/user/{id}` - Update user

## 🔄 Real-time Features

### SignalR Integration
- **DeliveryHub**: Real-time order status updates
- **Live Location Tracking**: Driver location updates
- **Order Notifications**: Instant order status changes
- **Chat System**: Customer-driver communication

### Frontend Real-time Updates
- Socket.IO client integration
- Automatic UI updates on order status changes
- Live location tracking on map
- Real-time notifications

## 🗄️ Database Schema

### Core Tables
- **Users**: Application users with roles
- **Orders**: Order information and status
- **OrderItems**: Individual order items
- **MenuItems**: Restaurant menu items
- **MenuCategories**: Menu item categories
- **Reviews**: Customer reviews and ratings
- **DeliveryPhotos**: Delivery confirmation photos

### Relationships
- Users can have multiple roles (Customer, Driver, Chef, Admin)
- Orders belong to customers and can be assigned to drivers
- Orders contain multiple order items
- Menu items belong to categories

## 🧪 Testing

### Backend Testing
```bash
dotnet test
```

### Frontend Testing
```bash
flutter test
```

### Integration Testing
- API endpoint testing with Postman
- Flutter integration tests
- End-to-end testing scenarios

## 📱 Platform Support

### Mobile Platforms
- **Android**: API level 21+ (Android 5.0+)
- **iOS**: iOS 11.0+

### Web Platform
- **Chrome**: Latest version
- **Firefox**: Latest version
- **Safari**: Latest version
- **Edge**: Latest version

### Desktop Platforms
- **Windows**: Windows 10+
- **macOS**: macOS 10.14+
- **Linux**: Ubuntu 18.04+

## 🚀 Deployment

### Backend Deployment
- **Azure App Service**: Recommended for production
- **Docker**: Containerized deployment
- **IIS**: Traditional Windows hosting

### Frontend Deployment
- **Google Play Store**: Android distribution
- **App Store**: iOS distribution
- **Web Hosting**: For web version deployment

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📞 Support

For support and inquiries:
- Email: tshifhiwam313@gmail.com
- Phone: +27 522 03897

## 🔄 Version History

- **v1.0.0** - Initial release with core functionality
  - User authentication and authorization
  - Order management system
  - Real-time tracking
  - Payment integration
  - Admin dashboard

## 🐛 Known Issues

- Payment method selection requires backend configuration
- Map integration may need API key configuration
- Push notifications require Firebase setup

## 📈 Future Enhancements

- **Multi-restaurant Support**: Support for multiple restaurants
- **Advanced Analytics**: Enhanced reporting and insights
- **Loyalty Program**: Customer rewards and points system
- **Advanced Chat**: Rich messaging with media support
- **AI Recommendations**: Personalized food recommendations
- **Delivery Scheduling**: Advanced delivery time scheduling
- **Multi-language Support**: Internationalization and localization

---

**Built with ❤️ by Tshifhiwa Muladzi**
