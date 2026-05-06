# Payment Method Backend Fixes

## Issue Summary
The payment method is not being logged correctly in the database and frontend is getting `RangeError(12)` instead of order confirmation. This is because:

1. Backend `CreateOrderRequest` DTO is missing `PaymentMethod` property
2. Backend `CreateOrder` method is not assigning the payment method to the order
3. Frontend is receiving error responses instead of proper `OrderResponse`

## Required Fixes

### 1. Add Missing DTO

**File:** Create `Chippy_Backend.DTOs.Orders.CreateOrderRequest` class:

```csharp
using System.ComponentModel.DataAnnotations;
using Chippy_Backend.Models;

namespace Chippy_Backend.DTOs.Orders
{
    public class CreateOrderRequest
    {
        [Required]
        [StringLength(500)]
        public string DeliveryAddress { get; set; } = string.Empty;

        [StringLength(200)]
        public string? DeliveryInstructions { get; set; }

        [Required]
        public decimal CustomerLatitude { get; set; }

        [Required]
        public decimal CustomerLongitude { get; set; }

        [Required]
        public PaymentMethod PaymentMethod { get; set; } // ADD THIS PROPERTY!
    }
}
```

### 2. Update CustomerController.CreateOrder Method

**File:** `Chippy_Backend.Controllers.CustomerController`

In the `CreateOrder` method, **add the PaymentMethod assignment**:

```csharp
// Around line 450-500 in CreateOrder method, find this order creation:
var order = new Order
{
    CustomerId = userId,
    DeliveryAddress = request.DeliveryAddress,
    DeliveryInstructions = request.DeliveryInstructions,
    CustomerLatitude = request.CustomerLatitude,
    CustomerLongitude = request.CustomerLongitude,
    Subtotal = subtotal,
    DeliveryFee = deliveryFee,
    Total = total,
    Status = OrderStatus.Pending,
    PaymentStatus = PaymentStatus.Pending,
    PaymentMethod = request.PaymentMethod, // ADD THIS LINE!
    EstimatedDeliveryTimeMinutes = routeInfo?.DurationMinutes,
    EstimatedDistanceKm = routeInfo?.DistanceKm
};
```

### 3. Update Method Signature

**File:** `Chippy_Backend.Controllers.CustomerController`

Change the method signature from:

```csharp
// OLD - Current method signature
[HttpPost("create-order")]
public async Task<IActionResult> CreateOrder([FromBody] Chippy_Backend.DTOs.Delivery.CreateOrderRequest request)
```

To:

```csharp
// NEW - Updated method signature
[HttpPost("create-order")]
public async Task<IActionResult> CreateOrder([FromBody] CreateOrderRequest request)
```

Make sure to add the import:
```csharp
using Chippy_Backend.DTOs.Orders;
```

### 4. Verify PaymentMethod Enum Values

**File:** `Chippy_Backend.Models.Order.cs` (or wherever PaymentMethod enum is defined)

Ensure your PaymentMethod enum has these values:
```csharp
public enum PaymentMethod
{
    Card = 0,             // Frontend sends 0
    CashOnDelivery = 1   // Frontend sends 1
}
```

### 5. Optional: Add Logging for Debugging

Add this line in the CreateOrder method to debug what payment method is received:

```csharp
// Add after the method signature, before order creation:
Console.WriteLine($"CreateOrder: Received PaymentMethod = {request.PaymentMethod} ({(int)request.PaymentMethod})");
```

## Expected Behavior After Fix

1. **Frontend Selection:** When user selects "Cash on Delivery", frontend sends `paymentMethod: 1`
2. **Backend Receives:** Backend receives `PaymentMethod.CashOnDelivery` in request
3. **Database:** Order is saved with `PaymentMethod = 1` in database
4. **Response:** Proper `OrderResponse` is returned to frontend
5. **Success:** User sees order confirmation instead of `RangeError`

## Testing

After implementing these fixes:
1. Select "Cash on Delivery" in frontend
2. Place order
3. Check database - PaymentMethod should be `1`
4. Frontend should navigate to order confirmation page

## Priority

**CRITICAL:** Without these backend changes, orders will always default to Card payment (0) regardless of user selection.
