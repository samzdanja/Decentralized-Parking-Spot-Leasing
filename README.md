# 🚗 Decentralized Parking Spot Leasing

A blockchain-based parking spot leasing system built on Stacks, enabling peer-to-peer parking space rentals through smart contracts.

## 🌟 Features

- **Register Parking Spots** 🅿️ - Owners can list their parking spaces with hourly rates
- **Book Spots** 📅 - Users can reserve parking spots for specific durations
- **Automatic Payments** 💰 - STX transfers handled automatically via smart contract  
- **Earnings Management** 📊 - Spot owners can withdraw their earnings anytime
- **Time-Based Bookings** ⏰ - Block-height based reservation system
- **Availability Tracking** 🔍 - Real-time spot availability status

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX tokens

### Deployment
```bash
clarinet console
::deploy_contract
```

## 📋 Contract Functions

### Public Functions

#### `register-spot`
Register a new parking spot for leasing
```clarity
(register-spot hourly-rate location)
```
- `hourly-rate`: Cost per block in microSTX
- `location`: String description of the parking spot location

#### `book-spot`
Book a parking spot for a specific duration
```clarity
(book-spot spot-id duration-blocks)
```
- `spot-id`: ID of the parking spot to book
- `duration-blocks`: Number of blocks to reserve the spot

#### `end-booking`
End an active booking (callable by renter, owner, or when expired)
```clarity
(end-booking booking-id)
```

#### `withdraw-earnings`
Withdraw accumulated earnings (for spot owners)
```clarity
(withdraw-earnings)
```

#### `update-spot-rate`
Update the hourly rate for your parking spot
```clarity
(update-spot-rate spot-id new-rate)
```

### Read-Only Functions

#### `get-spot-info`
Get details about a specific parking spot
```clarity
(get-spot-info spot-id)
```

#### `get-booking-info`
Get details about a specific booking
```clarity
(get-booking-info booking-id)
```

#### `get-available-spots`
Get list of currently available parking spot IDs
```clarity
(get-available-spots)
```

#### `calculate-cost`
Calculate the cost to book a spot for a given duration
```clarity
(calculate-cost spot-id duration-blocks)
```

## 💡 Usage Examples

### Register a Parking Spot
```clarity
(contract-call? .parking-contract register-spot u1000 "Downtown Main St, Spot #5")
```

### Book a Spot for 24 Blocks
```clarity
(contract-call? .parking-contract book-spot u1 u24)
```

### Check Available Spots
```clarity
(contract-call? .parking-contract get-available-spots)
```

### Withdraw Your Earnings
```clarity
(contract-call? .parking-contract withdraw-earnings)
```

## 🔧 Error Codes

- `u100` - Spot not found
- `u101` - Spot not available  
- `u102` - Insufficient payment
- `u103` - Not owner
- `u104` - Booking not found
- `u105` - Booking active
- `u106` - Unauthorized
- `u107` - No earnings to withdraw
- `u108` - Booking not expired

## 🏗️ Architecture

The contract uses three main data structures:
- **parking-spots**: Maps spot IDs to spot information
- **bookings**: Maps booking IDs to booking details  
- **owner-earnings**: Tracks accumulated earnings per owner

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

MIT License - see LICENSE file for details

---

Built with ❤️ on Stacks blockchain
