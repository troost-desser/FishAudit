# FishAudit

A Clarity smart contract for the Stacks blockchain that provides verifiable on-chain data for seafood freshness and sustainable fishing practices. This contract leverages oracle-based verification to ensure compliance with food safety standards and sustainable fishing certifications.

## Overview

FishAudit enables transparent tracking of seafood batches from catch to consumer, recording critical data such as catch location, temperature, freshness status, and sustainability certifications. Authorized oracles perform independent verification of batch data, ensuring trustworthy information throughout the supply chain.

## Features

- **Batch Registration**: Authorized suppliers can register seafood batches with comprehensive catch information
- **Oracle Verification**: Independent oracles verify batch authenticity and compliance
- **Freshness Tracking**: Automated freshness calculation based on catch date and temperature
- **Temperature Monitoring**: Real-time temperature updates with automatic freshness recalculation
- **Compliance Checks**: Multiple compliance verifications per batch with detailed audit trails
- **Sustainable Fishing**: Track and verify sustainable fishing certifications
- **Access Control**: Role-based authorization for suppliers and oracles
- **Data Transparency**: All batch data and compliance checks are publicly queryable

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Data Structures

#### Fish Batch
Each batch contains:
- Supplier address (principal)
- Species name (string, max 50 characters)
- Catch date (block height)
- Catch location (string, max 100 characters)
- Weight in kilograms (uint)
- Temperature in Celsius (int)
- Freshness status (uint: 1=FRESH, 2=ACCEPTABLE, 3=EXPIRED)
- Sustainable certification flag (bool)
- Oracle verification status (bool)
- Oracle verifier address (optional principal)
- Verification timestamp (optional uint)
- Metadata URI (optional string, max 256 characters)

#### Compliance Check
Each compliance check records:
- Checker address (principal)
- Check type (string, max 50 characters)
- Pass/fail status (bool)
- Timestamp (block height)
- Notes (string, max 256 characters)

### Freshness Calculation Logic

The contract automatically calculates freshness based on:
- **Temperature ≤ 4°C (Cold chain maintained)**:
  - 0-3 days: FRESH (status 1)
  - 4-7 days: ACCEPTABLE (status 2)
  - 7+ days: EXPIRED (status 3)
- **Temperature > 4°C**:
  - 0-1 days: ACCEPTABLE (status 2)
  - 1+ days: EXPIRED (status 3)

Note: 1 day ≈ 144 blocks (assuming 10-minute block times)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FishAudit
```

2. Navigate to the contract directory:
```bash
cd FishAudit_contract
```

3. Install dependencies (if any):
```bash
npm install
```

4. Verify the contract setup:
```bash
clarinet check
```

## Usage Examples

### Initialize the Contract

The contract owner must initialize the contract first:

```clarity
(contract-call? .FishAudit initialize)
```

### Authorize a Supplier

Only the contract owner can authorize suppliers:

```clarity
(contract-call? .FishAudit authorize-supplier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Authorize an Oracle

Only the contract owner can authorize oracles:

```clarity
(contract-call? .FishAudit authorize-oracle 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Register a Fish Batch

Authorized suppliers can register new batches:

```clarity
(contract-call? .FishAudit register-batch
  "Atlantic Salmon"              ;; species
  u1000                          ;; catch-date (block height)
  "North Atlantic, 45°N 30°W"   ;; catch-location
  u250                           ;; weight-kg
  2                              ;; temperature-celsius
  true                           ;; sustainable-certified
  (some "ipfs://QmX...")         ;; metadata-uri
)
```

### Verify a Batch (Oracle)

Authorized oracles can verify batches:

```clarity
(contract-call? .FishAudit verify-batch
  u1     ;; batch-id
  true   ;; verified
  u1     ;; new-freshness-status (1=FRESH)
)
```

### Add Compliance Check

Oracles can add compliance checks:

```clarity
(contract-call? .FishAudit add-compliance-check
  u1                           ;; batch-id
  "Heavy Metal Test"           ;; check-type
  true                         ;; passed
  "Mercury levels: 0.05ppm"    ;; notes
)
```

### Update Temperature

Suppliers or oracles can update batch temperature:

```clarity
(contract-call? .FishAudit update-temperature
  u1   ;; batch-id
  3    ;; new-temperature (Celsius)
)
```

### Query Batch Information

Anyone can read batch data:

```clarity
(contract-call? .FishAudit get-batch u1)
```

### Check Batch Safety

Verify if a batch is safe for consumption:

```clarity
(contract-call? .FishAudit is-batch-safe u1)
```

Returns:
```clarity
{
  is-safe: bool,           ;; true if verified and fresh/acceptable
  freshness-status: uint,  ;; 1=FRESH, 2=ACCEPTABLE, 3=EXPIRED
  verified: bool           ;; oracle verification status
}
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract by setting the contract owner as the first authorized oracle and supplier.
- **Access**: Owner only
- **Returns**: `(ok true)` on success

#### `register-batch(...)`
Registers a new seafood batch with comprehensive information.
- **Access**: Authorized suppliers only
- **Parameters**:
  - `species`: Species name (string-ascii 50)
  - `catch-date`: Catch date as block height (uint)
  - `catch-location`: Location description (string-ascii 100)
  - `weight-kg`: Weight in kilograms (uint, must be > 0)
  - `temperature-celsius`: Current temperature (int)
  - `sustainable-certified`: Sustainability flag (bool)
  - `metadata-uri`: Optional URI for additional data (optional string-ascii 256)
- **Returns**: `(ok batch-id)` - The newly created batch ID

#### `verify-batch(batch-id, verified, new-freshness-status)`
Oracle verification of a batch with freshness assessment.
- **Access**: Authorized oracles only
- **Parameters**:
  - `batch-id`: Batch to verify (uint)
  - `verified`: Verification result (bool)
  - `new-freshness-status`: Updated status (uint: 1, 2, or 3)
- **Returns**: `(ok true)` on success

#### `add-compliance-check(batch-id, check-type, passed, notes)`
Adds a compliance check record for a batch.
- **Access**: Authorized oracles only
- **Parameters**:
  - `batch-id`: Target batch (uint)
  - `check-type`: Type of check performed (string-ascii 50)
  - `passed`: Check result (bool)
  - `notes`: Additional information (string-ascii 256)
- **Returns**: `(ok check-id)` - The new check ID

#### `update-temperature(batch-id, new-temperature)`
Updates batch temperature and recalculates freshness.
- **Access**: Batch supplier or authorized oracles
- **Parameters**:
  - `batch-id`: Target batch (uint)
  - `new-temperature`: New temperature in Celsius (int)
- **Returns**: `(ok new-freshness-status)` - Updated freshness status

#### `authorize-oracle(oracle)`
Grants oracle authorization to a principal.
- **Access**: Owner only
- **Parameters**: `oracle` - Principal to authorize
- **Returns**: `(ok true)` on success

#### `revoke-oracle(oracle)`
Revokes oracle authorization from a principal.
- **Access**: Owner only
- **Parameters**: `oracle` - Principal to revoke
- **Returns**: `(ok true)` on success

#### `authorize-supplier(supplier)`
Grants supplier authorization to a principal.
- **Access**: Owner only
- **Parameters**: `supplier` - Principal to authorize
- **Returns**: `(ok true)` on success

#### `revoke-supplier(supplier)`
Revokes supplier authorization from a principal.
- **Access**: Owner only
- **Parameters**: `supplier` - Principal to revoke
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### `get-batch(batch-id)`
Retrieves complete batch information.
- **Parameters**: `batch-id` (uint)
- **Returns**: `(ok (optional batch-data))`

#### `get-compliance-check(batch-id, check-id)`
Retrieves a specific compliance check.
- **Parameters**: `batch-id` (uint), `check-id` (uint)
- **Returns**: `(ok (optional check-data))`

#### `get-batch-check-count(batch-id)`
Gets the total number of compliance checks for a batch.
- **Parameters**: `batch-id` (uint)
- **Returns**: `(ok {count: uint})`

#### `is-authorized-oracle(oracle)`
Checks if a principal is an authorized oracle.
- **Parameters**: `oracle` (principal)
- **Returns**: `bool`

#### `is-authorized-supplier(supplier)`
Checks if a principal is an authorized supplier.
- **Parameters**: `supplier` (principal)
- **Returns**: `bool`

#### `get-next-batch-id()`
Returns the next batch ID that will be assigned.
- **Returns**: `(ok uint)`

#### `is-batch-safe(batch-id)`
Comprehensive safety check for a batch.
- **Parameters**: `batch-id` (uint)
- **Returns**: `(ok {is-safe: bool, freshness-status: uint, verified: bool})`

### Error Codes

- `u100`: Owner only operation
- `u101`: Batch not found
- `u102`: Already exists
- `u103`: Not authorized
- `u104`: Invalid data
- `u105`: Oracle not authorized
- `u106`: Batch expired

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet console
```

2. Initialize the contract:
```clarity
(contract-call? .FishAudit initialize)
```

3. Test basic operations in the console.

### Testnet Deployment

1. Configure your testnet settings in `FishAudit_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Initialize the deployed contract:
```bash
clarinet run --testnet -c "(contract-call? .FishAudit initialize)"
```

### Mainnet Deployment

1. Review and update `FishAudit_contract/settings/Mainnet.toml`

2. Ensure thorough testing on testnet first

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the contract and configure authorized participants:
```bash
# Initialize
clarinet run --mainnet -c "(contract-call? .FishAudit initialize)"

# Authorize oracles and suppliers
clarinet run --mainnet -c "(contract-call? .FishAudit authorize-oracle '<oracle-address>)"
clarinet run --mainnet -c "(contract-call? .FishAudit authorize-supplier '<supplier-address>)"
```

## Security Considerations

### Access Control
- **Owner privileges**: Only the contract owner can authorize/revoke oracles and suppliers
- **Supplier restrictions**: Only authorized suppliers can register batches
- **Oracle restrictions**: Only authorized oracles can verify batches and add compliance checks
- **Temperature updates**: Limited to batch suppliers and oracles to prevent tampering

### Data Integrity
- **Immutable records**: Once created, batch core data cannot be modified (only temperature and freshness status can be updated)
- **Oracle verification**: Independent verification provides a trust layer beyond supplier self-reporting
- **Audit trail**: All compliance checks are permanently recorded with timestamps and checker addresses

### Best Practices
1. **Oracle selection**: Choose reputable, independent oracles for verification
2. **Supplier vetting**: Thoroughly vet suppliers before authorization
3. **Regular monitoring**: Monitor batch registrations and verification patterns
4. **Temperature validation**: Implement off-chain systems to ensure accurate temperature reporting
5. **Metadata backup**: Store detailed batch information in decentralized storage (IPFS) referenced by metadata-uri
6. **Key management**: Secure private keys for owner, oracle, and supplier accounts
7. **Gas estimation**: Test transactions on testnet to estimate transaction costs

### Known Limitations
- Block time variance: Freshness calculations assume 10-minute block times, which may vary
- Temperature accuracy: Contract relies on honest temperature reporting by suppliers
- No batch deletion: Once registered, batches remain on-chain permanently
- Storage costs: Each batch and compliance check consumes blockchain storage

## Integration Guidelines

### For Suppliers
1. Obtain authorization from contract owner
2. Integrate batch registration into your catch recording system
3. Update temperature readings regularly throughout cold chain
4. Store detailed metadata (photos, documents) on IPFS and reference in metadata-uri

### For Oracles
1. Establish verification procedures for:
   - Species identification
   - Temperature validation
   - Sustainability certification verification
   - Laboratory test results
2. Implement automated or semi-automated verification workflows
3. Document verification methodology in compliance check notes

### For Consumers/Retailers
1. Query batch information using batch IDs (from QR codes, labels, etc.)
2. Verify `is-batch-safe` status before accepting shipments
3. Check compliance check history for quality assurance
4. Monitor temperature update history for cold chain integrity

## Development and Testing

### Running Tests

```bash
clarinet test
```

### Code Coverage

```bash
clarinet check
```

### Console Testing

```bash
clarinet console
```

Example test sequence:
```clarity
;; Initialize
(contract-call? .FishAudit initialize)

;; Register a batch
(contract-call? .FishAudit register-batch "Tuna" u1000 "Pacific" u100 2 true none)

;; Verify batch
(contract-call? .FishAudit verify-batch u1 true u1)

;; Check safety
(contract-call? .FishAudit is-batch-safe u1)
```

## Contributing

Contributions are welcome. Please ensure:
- All tests pass
- Code follows Clarity best practices
- Security considerations are addressed
- Documentation is updated

## License

This project is provided as-is for educational and commercial use. Please review and comply with applicable food safety regulations in your jurisdiction.

## Support and Contact

For questions, issues, or integration support, please open an issue in the project repository.

## Version History

### v1.0.0
- Initial release
- Basic batch registration and tracking
- Oracle verification system
- Compliance check functionality
- Freshness calculation based on temperature and age
- Role-based access control for suppliers and oracles
