# Documentary Rights

An IP registry smart contract for documentary film rights and subject matter licensing on the Stacks blockchain.

## Description

Documentary Rights is a Clarity smart contract that manages the registration of documentary projects, licensing of subject matter rights, and tracking of rights ownership. The contract provides a decentralized system for documentary producers to register their projects and obtain licenses from rights holders for featuring people, events, locations, and organizations in their films.

## Features

- **Documentary Registration**: Register documentary projects with title, description, and producer information
- **Subject Matter Registry**: Register rights for people, events, locations, and organizations that may be featured in documentaries
- **License Management**: Grant, track, and revoke licenses between documentary producers and subject matter rights holders
- **Rights Transfer**: Transfer subject matter rights between parties
- **License Validation**: Verify license validity, expiration, and active status
- **Multiple License Types**: Support for exclusive, non-exclusive, and perpetual licenses
- **Reverse Lookups**: Track documentaries by producer and subject matters by rights holder
- **Status Management**: Enable/disable documentaries and subject matters

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Name**: documentary-rights
- **Version**: 1.0.0

### Data Structures

#### Documentaries
- `documentary-id`: Unique identifier (uint)
- `title`: Project title (string-ascii 256)
- `producer`: Principal address of the producer
- `registered-at`: Block height at registration
- `description`: Project description (string-utf8 1024)
- `active`: Status flag (bool)

#### Subject Matters
- `subject-id`: Unique identifier (uint)
- `name`: Subject name (string-utf8 256)
- `subject-type`: Type classification (string-ascii 64) - "person", "event", "location", "organization"
- `rights-holder`: Principal address of rights owner
- `registered-at`: Block height at registration
- `description`: Subject description (string-utf8 1024)
- `active`: Status flag (bool)

#### Licenses
- `license-id`: Unique identifier (uint)
- `documentary-id`: Associated documentary
- `subject-id`: Associated subject matter
- `licensee`: Documentary producer principal
- `licensor`: Rights holder principal
- `granted-at`: Block height when granted
- `expires-at`: Expiration block height (u0 for perpetual)
- `license-type`: Type of license (string-ascii 64) - "exclusive", "non-exclusive", "perpetual"
- `terms`: License terms (string-utf8 512)
- `active`: Status flag (bool)

### Error Codes

- `ERR-NOT-AUTHORIZED (u100)`: Caller lacks permission for the operation
- `ERR-ALREADY-REGISTERED (u101)`: Entity already exists
- `ERR-NOT-FOUND (u102)`: Requested entity does not exist
- `ERR-INVALID-LICENSE (u103)`: License parameters are invalid
- `ERR-LICENSE-EXPIRED (u104)`: License has expired
- `ERR-INVALID-PARAMETERS (u105)`: Function parameters are invalid
- `ERR-RIGHTS-ALREADY-GRANTED (u106)`: License already exists for this combination
- `ERR-RIGHTS-NOT-GRANTED (u107)`: License not found for this combination

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for development dependencies)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd documentary-rights
```

2. Navigate to the contract directory:
```bash
cd documentary-rights_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract integrity:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering a Documentary

```clarity
;; Register a new documentary project
(contract-call? .documentary-rights register-documentary
  "My Documentary Title"
  u"A compelling story about...")
;; Returns: (ok u1) - documentary ID
```

### Registering Subject Matter Rights

```clarity
;; Register a person's rights
(contract-call? .documentary-rights register-subject-matter
  u"John Doe"
  "person"
  u"Documentary subject with exclusive story rights")
;; Returns: (ok u1) - subject ID
```

### Granting a License

```clarity
;; Grant a license for a documentary to feature a subject
(contract-call? .documentary-rights grant-license
  u1              ;; documentary-id
  u1              ;; subject-id
  'ST1...PRODUCER ;; licensee principal
  u105000         ;; expires-at block height (or u0 for perpetual)
  "non-exclusive"
  u"Subject may appear in documentary. Attribution required.")
;; Returns: (ok u1) - license ID
```

### Checking License Validity

```clarity
;; Verify if a license is valid and active
(contract-call? .documentary-rights is-license-valid u1)
;; Returns: (ok true) or (ok false)
```

### Transferring Rights

```clarity
;; Transfer subject matter rights to a new holder
(contract-call? .documentary-rights transfer-subject-rights
  u1              ;; subject-id
  'ST2...NEWHOLDER) ;; new rights holder principal
;; Returns: (ok true)
```

### Revoking a License

```clarity
;; Revoke a previously granted license
(contract-call? .documentary-rights revoke-license u1)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### `register-documentary`
Registers a new documentary project.

**Parameters:**
- `title` (string-ascii 256): Documentary title
- `description` (string-utf8 1024): Project description

**Returns:** `(ok uint)` - New documentary ID

**Authorization:** Anyone can register

---

#### `register-subject-matter`
Registers subject matter rights (person, event, location, organization).

**Parameters:**
- `name` (string-utf8 256): Subject name
- `subject-type` (string-ascii 64): Type classification
- `description` (string-utf8 1024): Subject description

**Returns:** `(ok uint)` - New subject ID

**Authorization:** Anyone can register

---

#### `grant-license`
Grants a license for a documentary to use subject matter.

**Parameters:**
- `documentary-id` (uint): Target documentary
- `subject-id` (uint): Target subject matter
- `licensee` (principal): Documentary producer
- `expires-at` (uint): Expiration block height (u0 for perpetual)
- `license-type` (string-ascii 64): License type
- `terms` (string-utf8 512): License terms

**Returns:** `(ok uint)` - New license ID

**Authorization:** Must be called by subject matter rights holder

**Validations:**
- Caller must be the rights holder
- Documentary and subject matter must be active
- No existing license for this combination
- Expiration must be in future or u0

---

#### `revoke-license`
Revokes an active license.

**Parameters:**
- `license-id` (uint): License to revoke

**Returns:** `(ok true)`

**Authorization:** Must be called by licensor

---

#### `update-documentary-status`
Updates the active status of a documentary.

**Parameters:**
- `documentary-id` (uint): Documentary to update
- `active` (bool): New status

**Returns:** `(ok true)`

**Authorization:** Must be called by documentary producer

---

#### `update-subject-matter-status`
Updates the active status of subject matter.

**Parameters:**
- `subject-id` (uint): Subject matter to update
- `active` (bool): New status

**Returns:** `(ok true)`

**Authorization:** Must be called by rights holder

---

#### `transfer-subject-rights`
Transfers subject matter rights to a new holder.

**Parameters:**
- `subject-id` (uint): Subject matter to transfer
- `new-rights-holder` (principal): New owner

**Returns:** `(ok true)`

**Authorization:** Must be called by current rights holder

---

### Read-Only Functions

#### `get-documentary`
Retrieves documentary details by ID.

**Parameters:** `documentary-id` (uint)

**Returns:** `(ok (optional {...}))` - Documentary data or none

---

#### `get-subject-matter`
Retrieves subject matter details by ID.

**Parameters:** `subject-id` (uint)

**Returns:** `(ok (optional {...}))` - Subject matter data or none

---

#### `get-license`
Retrieves license details by ID.

**Parameters:** `license-id` (uint)

**Returns:** `(ok (optional {...}))` - License data or none

---

#### `get-documentary-subject-license`
Retrieves license ID for a documentary-subject combination.

**Parameters:**
- `documentary-id` (uint)
- `subject-id` (uint)

**Returns:** `(ok (optional {license-id: uint}))` - License reference or none

---

#### `is-license-valid`
Checks if a license is valid (exists, active, and not expired).

**Parameters:** `license-id` (uint)

**Returns:** `(ok bool)` - Validity status

---

#### `is-producer`
Verifies if a principal is the producer of a documentary.

**Parameters:**
- `producer` (principal)
- `documentary-id` (uint)

**Returns:** `(ok bool)` - Producer status

---

#### `is-rights-holder`
Verifies if a principal is the rights holder for subject matter.

**Parameters:**
- `rights-holder` (principal)
- `subject-id` (uint)

**Returns:** `(ok bool)` - Rights holder status

---

#### `get-documentary-count`
Returns the total number of registered documentaries.

**Returns:** `(ok uint)` - Documentary count

---

#### `get-subject-matter-count`
Returns the total number of registered subject matters.

**Returns:** `(ok uint)` - Subject matter count

---

#### `get-license-count`
Returns the total number of issued licenses.

**Returns:** `(ok uint)` - License count

---

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .documentary-rights register-documentary "Test Doc" u"Description")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify contract deployment on Stacks Explorer

## Security Notes

### Authorization Controls

- **Rights Holder Verification**: Only rights holders can grant licenses for their subject matters
- **Producer Verification**: Only producers can update their documentary status
- **Ownership Transfer**: Rights transfers require authorization from current holder

### Validation Checks

- **Parameter Validation**: All inputs are validated for non-empty strings and valid ranges
- **Duplicate Prevention**: Prevents duplicate licenses for the same documentary-subject combination
- **Expiration Validation**: Ensures expiration dates are in the future or perpetual
- **Active Status Checks**: Verifies entities are active before license creation

### Best Practices

1. **License Expiration**: Always set appropriate expiration dates or use u0 for perpetual licenses
2. **Status Management**: Deactivate documentaries or subject matters instead of attempting deletion
3. **Rights Transfer**: Verify recipient address before transferring rights
4. **License Revocation**: Rights holders can revoke licenses at any time; licensees should be aware
5. **Immutability**: Registered data cannot be modified, only deactivated; ensure accuracy before registration

### Known Limitations

- Once registered, documentary and subject matter details cannot be edited (only active status)
- License terms are stored as strings and not programmatically enforced on-chain
- No built-in payment mechanism; financial arrangements must be handled off-chain or via separate contracts
- Maximum string lengths are enforced (titles: 256 chars, descriptions: 1024 chars)

### Audit Recommendations

Before mainnet deployment, consider:
- Professional security audit of the contract code
- Comprehensive test coverage for all edge cases
- Integration testing with frontend applications
- Gas cost optimization analysis
- Emergency pause mechanism evaluation

## License

[Specify your license here]

## Contributing

[Specify contribution guidelines here]

## Support

For questions or issues, please [create an issue](link-to-issues) or contact [contact-info].
