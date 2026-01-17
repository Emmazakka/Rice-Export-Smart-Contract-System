A blockchain-based solution for automating rice export agreements, payments, and customs documentation using Clarity smart contracts on the Stacks blockchain.

## 🎯 Problem Statement

Export contracts for rice are often plagued by:
- 💸 Payment delays and fraud
- 📋 Complex customs documentation
- 🤝 Lack of trust between parties
- 🔍 Poor transparency in the export process

## 💡 Solution

This smart contract system automates export agreements with:
- 🔒 **Escrow for international payments** - Secure fund holding until conditions are met
- 🏛️ **Customs clearance records** - Immutable blockchain storage of documentation
- ✅ **Automated fund release** - Payments triggered by verified shipment delivery

## 🚀 Key Features

- **Contract Creation**: Exporters create contracts with importers
- **Secure Escrow**: Importers deposit funds safely held in smart contract
- **Customs Integration**: Blockchain-based customs clearance tracking
- **Shipment Verification**: Automated verification of delivery
- **Automated Payments**: Funds released when all conditions are met
- **Contract Cancellation**: Parties can cancel contracts before fund release with automatic refunds
- **Late Delivery Penalties**: Automatic deductions for delayed shipments

## 📦 Installation

```bash
git clone https://github.com/yourusername/Rice-Export-Smart-Contract-System
cd Rice-Export-Smart-Contract-System
npm install
```

## 🛠️ Usage

### 1. Create Export Contract
```clarity
(contract-call? .Rice-Export-Smart-Contract-System create-export-contract 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; importer address
  u1000                                           ;; rice quantity
  u50)                                           ;; price per unit
```

### 2. Deposit Funds (Importer)
```clarity
(contract-call? .Rice-Export-Smart-Contract-System deposit-funds u1)
```

### 3. Submit Customs Clearance (Exporter)
```clarity
(contract-call? .Rice-Export-Smart-Contract-System submit-customs-clearance 
  u1                                              ;; contract ID
  "abc123def456")                                ;; documentation hash
```

### 4. Approve Customs (Customs Authority)
```clarity
(contract-call? .Rice-Export-Smart-Contract-System approve-customs-clearance u1)
```

### 5. Submit Shipment Details (Exporter)
```clarity
(contract-call? .Rice-Export-Smart-Contract-System submit-shipment-verification
  u1                                              ;; contract ID
  "TRACK123456"                                  ;; tracking number
  u1000                                          ;; departure date
  u1100)                                         ;; estimated arrival
```

### 6. Verify Receipt (Importer)
```clarity
(contract-call? .Rice-Export-Smart-Contract-System verify-shipment-receipt u1)
```

### 7. Release Funds
```clarity
(contract-call? .Rice-Export-Smart-Contract-System release-funds u1)
### 8. Cancel Contract (Exporter or Importer)
```clarity
(contract-call? .Rice-Export-Smart-Contract-System cancel-contract u1)
```
```

## 📊 Contract States

| State | Description | Next Actions |
|-------|-------------|--------------|
| `created` | 📝 Contract created | Importer deposits funds |
| `funded` | 💰 Funds in escrow | Submit customs clearance |
| `cancelled` | ❌ Contract cancelled | No further actions |
| `customs-cleared` | ✅ Customs approved | Submit shipment details |
| `shipped` | 🚢 Goods shipped | Verify receipt |
| `delivered` | 📦 Goods received | Release funds |
| `completed` | ✨ Payment released | Contract finished |

## 🔍 Read-Only Functions

- `get-contract-details`: View contract information
- `get-escrow-status`: Check escrow fund status
- `get-customs-status`: View customs clearance details
- `get-shipment-status`: Track shipment information
- `get-next-contract-id`: Get next available contract ID

## 🧪 Testing

```bash
clarinet test
```

## 🔒 Security Features

- **Access Control**: Role-based permissions for each function
- **State Validation**: Prevents invalid state transitions
- **Fund Safety**: Escrow protects both parties
- **Immutable Records**: Blockchain storage ensures transparency

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

MIT License - see LICENSE file for details

## 🆘 Support

For questions or issues, please open a GitHub issue or contact the development team.

---

Made with ❤️ for the global rice trade industry

## ⭐ Contract Rating System

- **Post-Completion Ratings**: Both exporters and importers can rate completed contracts on a 1-5 scale
- **Detailed Reviews**: Include written feedback up to 200 characters for comprehensive evaluation
- **Average Rating Calculation**: Automatic computation of average ratings from both parties
- **Reputation Building**: Helps establish trust and reputation in the rice export ecosystem

### Rate a Contract
```clarity
(contract-call? .Rice-Export-Smart-Contract-System rate-contract
  u1                                              ;; contract ID
  u5                                              ;; rating (1-5)
  "Excellent service and quality!")              ;; review text
```

### View Ratings
```clarity
;; Get specific rating
(get-contract-rating u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get average rating
(get-average-rating u1)
```

---

## ⚡ Late Delivery Penalty System

- **Automatic Penalty Calculation**: Deducts 5% of contract value for late deliveries beyond estimated arrival date

- **Importer Protection**: Ensures timely performance and compensates for delays

- **Transparent Enforcement**: Blockchain-verified penalties applied during fund release

### Penalty Application

Penalties are automatically calculated and applied when funds are released if the current block height exceeds the estimated arrival date.

---
