# Food Safety Certification & Supply Chain Tracking System

A decentralized blockchain platform built on Stacks for managing food safety certifications, supply chain traceability, and inspector credentials with immutable audit trails.

## Overview

This smart contract provides a comprehensive system for tracking food products from production through distribution, managing multiple certification types, and maintaining transparent audit trails for all certification actions.

## Features

### Core Functionality

- **Product Registration**: Register food products with complete metadata including producer, origin, production date, and batch numbers
- **Certification Management**: Issue, renew, and revoke food safety certifications
- **Inspector Authorization**: Manage authorized inspectors for different certification types
- **Supply Chain Tracking**: Record and track product movement with environmental data
- **Audit Trails**: Maintain immutable history of all certification actions
- **Ownership Transfer**: Transfer product ownership between producers

### Supported Certification Types

1. Organic (cert-type-organic: u1)
2. Halal (cert-type-halal: u2)
3. Kosher (cert-type-kosher: u3)
4. Non-GMO (cert-type-non-gmo: u4)
5. Fair Trade (cert-type-fair-trade: u5)
6. Gluten-Free (cert-type-gluten-free: u6)
7. Vegan (cert-type-vegan: u7)

## Contract Architecture

### Data Structures

**Product Registry**
- Stores complete product information
- Tracks producer, category, origin, production date
- Maintains active/inactive status

**Certificate Storage**
- Manages issued certifications
- Records inspector, issuance and expiration dates
- Stores document hash for verification
- Tracks validity status

**Inspector Registry**
- Authorizes inspectors per certification type
- Records authorization details and status
- Maintains inspector names and credentials

**Supply Chain Log**
- Records all product movement events
- Captures location, timestamp, and handler
- Stores environmental data (temperature, humidity)

**Certification History**
- Maintains audit trail of all certification actions
- Records action type, timestamp, and responsible party
- Stores detailed reasoning for each action

## Public Functions

### Product Management

**register-product**
```clarity
(register-product 
  (product-id (string-ascii 64))
  (name (string-utf8 256))
  (category (string-ascii 32))
  (origin (string-utf8 128))
  (production-date uint)
  (batch-number (string-ascii 32)))
```
Registers a new food product with complete metadata and creates initial supply chain event.

**update-product-status**
```clarity
(update-product-status 
  (product-id (string-ascii 64)) 
  (new-status bool))
```
Updates product active/inactive status. Only product producer can update.

**transfer-ownership**
```clarity
(transfer-ownership 
  (product-id (string-ascii 64))
  (new-producer principal))
```
Transfers product ownership to a new producer with supply chain event logging.

### Inspector Management

**authorize-inspector**
```clarity
(authorize-inspector 
  (inspector principal)
  (cert-type uint)
  (inspector-name (string-utf8 128)))
```
Authorizes an inspector for a specific certification type. Contract owner only.

**revoke-inspector**
```clarity
(revoke-inspector 
  (inspector principal) 
  (cert-type uint))
```
Revokes inspector authorization. Contract owner only.

### Certification Operations

**issue-certificate**
```clarity
(issue-certificate
  (product-id (string-ascii 64))
  (cert-type uint)
  (expires-at uint)
  (document-hash (buff 32))
  (notes (string-utf8 512)))
```
Issues a new food safety certification. Requires authorized inspector for the certification type.

**renew-certificate**
```clarity
(renew-certificate
  (product-id (string-ascii 64))
  (cert-type uint)
  (new-expires-at uint)
  (new-document-hash (buff 32))
  (notes (string-utf8 512)))
```
Renews existing certification with new expiration date and document hash.

**revoke-certificate**
```clarity
(revoke-certificate
  (product-id (string-ascii 64))
  (cert-type uint)
  (reason (string-utf8 256)))
```
Revokes certificate for violations or non-compliance. Authorized inspectors only.

### Supply Chain Tracking

**add-supply-chain-event**
```clarity
(add-supply-chain-event
  (product-id (string-ascii 64))
  (event-type (string-ascii 32))
  (location (string-utf8 128))
  (notes (string-utf8 256))
  (temperature (optional int))
  (humidity (optional uint)))
```
Adds supply chain event with optional environmental data. Product producer or authorized inspectors only.

### Batch Operations

**batch-verify-organic**
```clarity
(batch-verify-organic 
  (product-ids (list 10 (string-ascii 64))))
```
Verifies organic certification status for up to 10 products.

**batch-verify-halal**
```clarity
(batch-verify-halal 
  (product-ids (list 10 (string-ascii 64))))
```
Verifies halal certification status for up to 10 products.

**batch-verify-kosher**
```clarity
(batch-verify-kosher 
  (product-ids (list 10 (string-ascii 64))))
```
Verifies kosher certification status for up to 10 products.

### Verification Functions

**verify-all-certifications**
```clarity
(verify-all-certifications (product-id (string-ascii 64)))
```
Checks all seven certification types for a product.

**verify-organic-and-non-gmo**
```clarity
(verify-organic-and-non-gmo (product-id (string-ascii 64)))
```
Verifies organic and non-GMO certifications together.

**verify-religious-certs**
```clarity
(verify-religious-certs (product-id (string-ascii 64)))
```
Verifies halal and kosher certifications.

**verify-document-hash**
```clarity
(verify-document-hash 
  (product-id (string-ascii 64))
  (cert-type uint)
  (provided-hash (buff 32)))
```
Verifies certificate document hash integrity.

### Emergency Controls

**emergency-suspend**
```clarity
(emergency-suspend)
```
Suspends all contract operations. Contract owner only.

**resume-operations**
```clarity
(resume-operations)
```
Resumes contract operations after emergency. Contract owner only.

**emergency-revoke-certificate**
```clarity
(emergency-revoke-certificate
  (product-id (string-ascii 64))
  (cert-type uint)
  (reason (string-utf8 256)))
```
Emergency certificate revocation by contract owner.

## Read-Only Functions

**get-product-info**
```clarity
(get-product-info (product-id (string-ascii 64)))
```
Retrieves complete product information.

**get-valid-certificate**
```clarity
(get-valid-certificate 
  (product-id (string-ascii 64)) 
  (cert-type uint))
```
Gets valid certification if active and not expired.

**get-all-certifications**
```clarity
(get-all-certifications (product-id (string-ascii 64)))
```
Retrieves all active certifications for a product.

**get-supply-chain-event**
```clarity
(get-supply-chain-event 
  (product-id (string-ascii 64)) 
  (event-id uint))
```
Retrieves specific supply chain event details.

**get-history-entry**
```clarity
(get-history-entry 
  (product-id (string-ascii 64)) 
  (history-id uint))
```
Retrieves specific certification history entry.

**is-inspector-authorized**
```clarity
(is-inspector-authorized 
  (inspector principal) 
  (cert-type uint))
```
Checks if inspector is authorized for certification type.

**product-exists**
```clarity
(product-exists (product-id (string-ascii 64)))
```
Checks if product exists in registry.

**is-certificate-expired**
```clarity
(is-certificate-expired 
  (product-id (string-ascii 64)) 
  (cert-type uint))
```
Checks if certification has expired.

**get-contract-stats**
```clarity
(get-contract-stats)
```
Returns contract operational statistics.

**validate-product-integrity**
```clarity
(validate-product-integrity (product-id (string-ascii 64)))
```
Validates product data integrity.

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u1001): Caller lacks required permissions
- ERR-PRODUCT-NOT-FOUND (u1002): Product does not exist
- ERR-CERTIFICATE-NOT-FOUND (u1003): Certificate does not exist
- ERR-INVALID-CERTIFICATE-TYPE (u1004): Invalid certification type
- ERR-PRODUCT-ALREADY-EXISTS (u1005): Product ID already registered
- ERR-CERTIFICATE-EXPIRED (u1006): Certificate has expired
- ERR-INSPECTOR-NOT-AUTHORIZED (u1007): Inspector not authorized
- ERR-INVALID-INPUT (u1008): Invalid input parameters
- ERR-CERTIFICATE-ALREADY-ISSUED (u1009): Valid certificate already exists
- ERR-SUPPLY-CHAIN-EVENT-NOT-FOUND (u1010): Supply chain event not found

## Validation Rules

### Input Validation

- Product IDs: 1-64 ASCII characters
- Product names: Minimum 1 UTF-8 character, maximum 256
- Categories: 1-32 ASCII characters
- Origins: Minimum 1 UTF-8 character, maximum 128
- Batch numbers: 1-32 ASCII characters
- Temperature: -100 to 100 range
- Humidity: 0-100 percentage range
- Document hash: Non-empty 32-byte buffer

### Business Rules

- Only product producers can update product status or transfer ownership
- Only authorized inspectors can issue, renew, or revoke certificates for their certification type
- Certificates must have future expiration dates
- Products must exist before certificates can be issued
- Valid certificates cannot be re-issued until expired or revoked
- Supply chain events require producer or inspector authorization

## Security Features

- Contract owner controls for inspector authorization and emergency operations
- Input sanitization for batch numbers and other user-provided data
- Principal validation to prevent burn address usage
- Contract suspension capability for emergency situations
- Immutable audit trails for all certification actions
- Document hash verification for certificate authenticity

## Usage Examples

### Registering a Product

```clarity
(register-product 
  "PROD-2025-001" 
  u"Organic Strawberries" 
  "FRUIT" 
  u"California, USA" 
  u1697500000 
  "BATCH-2025-10-17")
```

### Authorizing an Inspector

```clarity
(authorize-inspector 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  cert-type-organic 
  u"John Smith - USDA Certified Organic Inspector")
```

### Issuing a Certificate

```clarity
(issue-certificate 
  "PROD-2025-001" 
  cert-type-organic 
  u1729200000 
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef 
  u"Annual inspection completed. All organic standards met.")
```

### Adding Supply Chain Event

```clarity
(add-supply-chain-event 
  "PROD-2025-001" 
  "TRANSPORT" 
  u"Distribution Center, Los Angeles" 
  u"Temperature-controlled transport" 
  (some 4) 
  (some u65))
```

## Deployment

1. Initialize contract deployment on Stacks blockchain
2. Run `initialize-contract` function to set up default admin inspector
3. Authorize additional inspectors for required certification types
4. Begin product registration and certification issuance

## Best Practices

- Always verify inspector authorization before issuing certificates
- Maintain detailed notes in certification actions for audit purposes
- Record supply chain events at each custody transfer point
- Include environmental data (temperature, humidity) for perishable products
- Regularly verify certificate validity and expiration dates
- Use document hashes to link on-chain certificates to off-chain documents

## Limitations

- Product queries by producer require external indexing
- Maximum 10 products per batch verification operation
- Supply chain events use sequential IDs requiring external tracking
- No built-in notification system for certificate expiration