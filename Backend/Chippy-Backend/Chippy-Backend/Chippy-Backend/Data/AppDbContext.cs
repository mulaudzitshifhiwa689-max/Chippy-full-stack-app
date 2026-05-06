using Chippy_Backend.Models;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace Chippy_Backend.Data
{
    public class AppDbContext : IdentityDbContext<ApplicationUser>
    {
        public AppDbContext(DbContextOptions<AppDbContext> options) : base(options)
        {
        }

        // Menu entities
        public DbSet<MenuCategory> MenuCategories { get; set; }
        public DbSet<MenuItem> MenuItems { get; set; }

        // Cart entities
        public DbSet<Cart> Carts { get; set; }
        public DbSet<CartItem> CartItems { get; set; }

        // Favourites entities
        public DbSet<Favourite> Favourites { get; set; }

        // Order entities
        public DbSet<Order> Orders { get; set; }
        public DbSet<OrderItem> OrderItems { get; set; }

        // Communication entities
        public DbSet<ChatMessage> ChatMessages { get; set; }

        // Review and rating entities
        public DbSet<Review> Reviews { get; set; }

        // Delivery confirmation entities
        public DbSet<DeliveryPhoto> DeliveryPhotos { get; set; }

        // Reordering entities
        public DbSet<SavedOrder> SavedOrders { get; set; }

        protected override void OnModelCreating(ModelBuilder builder)
        {
            base.OnModelCreating(builder);

            // Configure MenuItem relationships
            builder.Entity<MenuItem>()
                .HasOne(mi => mi.Category)
                .WithMany(mc => mc.MenuItems)
                .HasForeignKey(mi => mi.CategoryId)
                .OnDelete(DeleteBehavior.Cascade);

            // Configure decimal precision for Price
            builder.Entity<MenuItem>()
                .Property(mi => mi.Price)
                .HasPrecision(10, 2);

            // Configure Cart relationships
            builder.Entity<Cart>()
                .HasOne(c => c.User)
                .WithMany()
                .HasForeignKey(c => c.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<CartItem>()
                .HasOne(ci => ci.Cart)
                .WithMany(c => c.CartItems)
                .HasForeignKey(ci => ci.CartId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<CartItem>()
                .HasOne(ci => ci.MenuItem)
                .WithMany()
                .HasForeignKey(ci => ci.MenuItemId)
                .OnDelete(DeleteBehavior.Cascade);

            // Configure decimal precision for UnitPrice
            builder.Entity<CartItem>()
                .Property(ci => ci.UnitPrice)
                .HasPrecision(10, 2);

            // Ensure one cart per user
            builder.Entity<Cart>()
                .HasIndex(c => c.UserId)
                .IsUnique();

            // Configure Favourite relationships
            builder.Entity<Favourite>()
                .HasOne(f => f.User)
                .WithMany()
                .HasForeignKey(f => f.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<Favourite>()
                .HasOne(f => f.MenuItem)
                .WithMany()
                .HasForeignKey(f => f.MenuItemId)
                .OnDelete(DeleteBehavior.Cascade);

            // Ensure one favourite per user per menu item
            builder.Entity<Favourite>()
                .HasIndex(f => new { f.UserId, f.MenuItemId })
                .IsUnique();

            // Configure Order relationships
            builder.Entity<Order>()
                .HasOne(o => o.Customer)
                .WithMany()
                .HasForeignKey(o => o.CustomerId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<Order>()
                .HasOne(o => o.Driver)
                .WithMany()
                .HasForeignKey(o => o.DriverId)
                .OnDelete(DeleteBehavior.NoAction);

            builder.Entity<OrderItem>()
                .HasOne(oi => oi.Order)
                .WithMany(o => o.OrderItems)
                .HasForeignKey(oi => oi.OrderId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<OrderItem>()
                .HasOne(oi => oi.MenuItem)
                .WithMany()
                .HasForeignKey(oi => oi.MenuItemId)
                .OnDelete(DeleteBehavior.Cascade);

            // Configure decimal precision for Order prices
            builder.Entity<Order>()
                .Property(o => o.Subtotal)
                .HasPrecision(10, 2);

            builder.Entity<Order>()
                .Property(o => o.DeliveryFee)
                .HasPrecision(10, 2);

            builder.Entity<Order>()
                .Property(o => o.Total)
                .HasPrecision(10, 2);

            builder.Entity<OrderItem>()
                .Property(oi => oi.UnitPrice)
                .HasPrecision(10, 2);

            builder.Entity<OrderItem>()
                .Property(oi => oi.TotalPrice)
                .HasPrecision(10, 2);

            // Configure decimal precision for coordinates
            builder.Entity<Order>()
                .Property(o => o.CustomerLatitude)
                .HasPrecision(10, 8);

            builder.Entity<Order>()
                .Property(o => o.CustomerLongitude)
                .HasPrecision(11, 8);

            builder.Entity<Order>()
                .Property(o => o.DriverLatitude)
                .HasPrecision(10, 8);

            builder.Entity<Order>()
                .Property(o => o.DriverLongitude)
                .HasPrecision(11, 8);

            builder.Entity<Order>()
                .Property(o => o.EstimatedDistanceKm)
                .HasPrecision(10, 2);

            // Configure ChatMessage relationships
            builder.Entity<ChatMessage>()
                .HasOne(cm => cm.Order)
                .WithMany()
                .HasForeignKey(cm => cm.OrderId)
                .OnDelete(DeleteBehavior.NoAction);

            builder.Entity<ChatMessage>()
                .HasOne(cm => cm.Sender)
                .WithMany()
                .HasForeignKey(cm => cm.SenderId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<ChatMessage>()
                .HasOne(cm => cm.Receiver)
                .WithMany()
                .HasForeignKey(cm => cm.ReceiverId)
                .OnDelete(DeleteBehavior.NoAction);

            // Configure Review relationships
            builder.Entity<Review>()
                .HasOne(r => r.Reviewer)
                .WithMany()
                .HasForeignKey(r => r.ReviewerId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<Review>()
                .HasOne(r => r.Order)
                .WithMany()
                .HasForeignKey(r => r.OrderId)
                .OnDelete(DeleteBehavior.NoAction);

            builder.Entity<Review>()
                .HasOne(r => r.MenuItem)
                .WithMany()
                .HasForeignKey(r => r.MenuItemId)
                .OnDelete(DeleteBehavior.NoAction);

            builder.Entity<Review>()
                .HasOne(r => r.Reviewee)
                .WithMany()
                .HasForeignKey(r => r.RevieweeId)
                .OnDelete(DeleteBehavior.NoAction);

            // Ensure one review per user per order per type
            builder.Entity<Review>()
                .HasIndex(r => new { r.ReviewerId, r.OrderId, r.Type })
                .IsUnique();

            // Configure DeliveryPhoto relationships
            builder.Entity<DeliveryPhoto>()
                .HasOne(dp => dp.Order)
                .WithMany()
                .HasForeignKey(dp => dp.OrderId)
                .OnDelete(DeleteBehavior.NoAction);

            builder.Entity<DeliveryPhoto>()
                .HasOne(dp => dp.Driver)
                .WithMany()
                .HasForeignKey(dp => dp.DriverId)
                .OnDelete(DeleteBehavior.Cascade);

            // Configure decimal precision for coordinates in DeliveryPhoto
            builder.Entity<DeliveryPhoto>()
                .Property(dp => dp.Latitude)
                .HasPrecision(10, 8);

            builder.Entity<DeliveryPhoto>()
                .Property(dp => dp.Longitude)
                .HasPrecision(11, 8);

            // Configure SavedOrder relationships
            builder.Entity<SavedOrder>()
                .HasOne(so => so.User)
                .WithMany()
                .HasForeignKey(so => so.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            builder.Entity<SavedOrder>()
                .HasOne(so => so.OriginalOrder)
                .WithMany()
                .HasForeignKey(so => so.OriginalOrderId)
                .OnDelete(DeleteBehavior.NoAction);
        }
    }
}


