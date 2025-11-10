# PetAdopt - Pet Adoption Registry & Verification System

A blockchain-based smart contract for registering and verifying pet adoptions on the Stacks blockchain using Clarity.

## Overview

PetAdopt provides a transparent, immutable registry for pet adoptions that connects shelters and adopters. The contract ensures both parties approve the adoption and maintains a permanent record of pet adoptions on the blockchain.

## Features

- **Adoption Registration**: Shelters can register new pet adoptions with detailed information
- **Dual Approval System**: Both shelter and adopter must approve adoptions
- **Reference Management**: Add trusted references to fully approved adoptions
- **Adoption History**: Track all adoptions associated with users
- **Deactivation**: Mark adoptions as inactive when needed
- **Admin Controls**: Contract owner can pause operations for maintenance

## Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `contract-owner` | tx-sender | Address of the contract deployer |
| `err-owner-only` | u100 | Only contract owner can perform action |
| `err-not-authorized` | u101 | User not authorized for this action |
| `err-already-registered` | u102 | Resource already exists |
| `err-not-found` | u103 | Adoption record not found |
| `err-invalid-adopter` | u104 | Invalid adopter address |
| `err-already-approved` | u105 | Already approved by this party |
| `err-not-approved` | u106 | Adoption not fully approved |

## Data Structures

### Adoption Record
```clarity
{
    shelter: principal,              // Address of the shelter
    adopter: principal,              // Address of the adopter
    pet-details: (string-utf8 500), // Detailed pet information
    adoption-date: uint,             // Block height of creation
    pet-name: (string-utf8 100),    // Name of the pet
    approved-by-shelter: bool,       // Shelter approval status
    approved-by-adopter: bool,       // Adopter approval status
    active: bool                     // Whether adoption is active
}
```

### Data Maps
- **adoptions**: Maps adoption ID to adoption records
- **user-adoptions**: Maps user address to list of up to 10 adoption IDs
- **adoption-references**: Maps adoption ID to list of up to 5 reference addresses

## Read-Only Functions

### `get-adoption`
```clarity
(get-adoption (adoption-id uint))
```
Returns adoption details for a given ID.

**Parameters:**
- `adoption-id`: Unique identifier for the adoption

**Returns:** Adoption record or none

---

### `get-user-adoptions`
```clarity
(get-user-adoptions (user principal))
```
Returns list of adoption IDs associated with a user.

**Parameters:**
- `user`: Principal address of the user

**Returns:** List of adoption IDs (max 10)

---

### `get-adoption-references`
```clarity
(get-adoption-references (adoption-id uint))
```
Returns reference addresses for an adoption.

**Parameters:**
- `adoption-id`: Unique identifier for the adoption

**Returns:** List of principal addresses (max 5)

---

### `get-adoption-counter`
```clarity
(get-adoption-counter)
```
Returns the total number of adoptions created.

**Returns:** `(ok uint)` - Current adoption counter

---

### `is-contract-paused`
```clarity
(is-contract-paused)
```
Checks if the contract is currently paused.

**Returns:** `(ok bool)` - Pause status

---

### `is-adoption-fully-approved`
```clarity
(is-adoption-fully-approved (adoption-id uint))
```
Checks if both shelter and adopter have approved the adoption.

**Parameters:**
- `adoption-id`: Unique identifier for the adoption

**Returns:** `(ok bool)` or error if not found

## Public Functions

### `create-adoption`
```clarity
(create-adoption 
    (adopter principal)
    (pet-details (string-utf8 500))
    (pet-name (string-utf8 100)))
```
Creates a new adoption record. Called by the shelter.

**Parameters:**
- `adopter`: Principal address of the adopter
- `pet-details`: Description of the pet (max 500 characters)
- `pet-name`: Name of the pet (max 100 characters)

**Returns:** `(ok uint)` - New adoption ID

**Errors:**
- `err-not-authorized`: Contract is paused
- `err-invalid-adopter`: Shelter and adopter cannot be the same

**Behavior:**
- Automatically approves on behalf of shelter
- Adopter approval defaults to false
- Adds adoption to both shelter and adopter records

---

### `approve-adoption`
```clarity
(approve-adoption (adoption-id uint))
```
Approves an adoption. Can be called by shelter or adopter.

**Parameters:**
- `adoption-id`: Unique identifier for the adoption

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-authorized`: Contract paused or caller not a party
- `err-not-found`: Adoption doesn't exist
- `err-already-approved`: Already approved by this party

---

### `add-reference`
```clarity
(add-reference 
    (adoption-id uint) 
    (reference principal))
```
Adds a reference to a fully approved adoption.

**Parameters:**
- `adoption-id`: Unique identifier for the adoption
- `reference`: Principal address of the reference

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-authorized`: Contract paused or caller not a party
- `err-not-found`: Adoption doesn't exist
- `err-not-approved`: Adoption not fully approved by both parties

**Constraints:**
- Maximum 5 references per adoption
- Adoption must be approved by both parties

---

### `deactivate-adoption`
```clarity
(deactivate-adoption (adoption-id uint))
```
Marks an adoption as inactive. Can be called by shelter or adopter.

**Parameters:**
- `adoption-id`: Unique identifier for the adoption

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-authorized`: Caller not a party to the adoption
- `err-not-found`: Adoption doesn't exist or already inactive

---

### `toggle-pause`
```clarity
(toggle-pause)
```
Pauses or unpauses the contract. Owner only.

**Returns:** `(ok bool)` - New pause status

**Errors:**
- `err-owner-only`: Caller is not the contract owner

## Usage Examples

### Creating an Adoption
```clarity
;; Shelter creates adoption for new pet owner
(contract-call? .petadopt create-adoption
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u"Golden Retriever, 2 years old, vaccinated, house trained"
    u"Buddy")
```

### Adopter Approving Adoption
```clarity
;; Adopter confirms the adoption
(contract-call? .petadopt approve-adoption u1)
```

### Adding a Reference
```clarity
;; Add veterinarian as reference
(contract-call? .petadopt add-reference 
    u1 
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Checking Adoption Status
```clarity
;; Query adoption details
(contract-call? .petadopt get-adoption u1)

;; Check if fully approved
(contract-call? .petadopt is-adoption-fully-approved u1)
```

## Security Considerations

1. **Authorization**: Only parties involved in an adoption can modify it
2. **Dual Approval**: Both shelter and adopter must approve for full verification
3. **Immutable Records**: Adoption data cannot be deleted, only deactivated
4. **Owner Controls**: Contract owner can pause operations if needed
5. **Input Validation**: Shelter and adopter must be different addresses

## Limitations

- Maximum 10 adoptions per user address
- Maximum 5 references per adoption
- Pet details limited to 500 UTF-8 characters
- Pet name limited to 100 UTF-8 characters
- No modification of adoption details after creation
- No transfer of ownership between users

## Development

### Prerequisites
- Stacks blockchain node or testnet access
- Clarity CLI tools
- Stacks wallet for deployment

### Testing
```bash
# Run Clarity tests
clarinet test

# Check contract syntax
clarinet check
```

### Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```