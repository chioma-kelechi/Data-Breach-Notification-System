# Data Breach Notification System - Clarity Smart Contract

A robust blockchain-based system for transparent and immutable data breach reporting and tracking built on the Stacks blockchain using Clarity.

## Overview

This smart contract provides a decentralized platform for organizations to report, track, and manage data breach notifications with complete transparency and immutability. All breach records are permanently stored on-chain, ensuring accountability and regulatory compliance.

## Features

### Core Functionality
- **Organization Registration**: Register entities with unique administrators
- **Breach Reporting**: Submit detailed breach notifications with severity classification
- **Status Tracking**: Five-stage breach lifecycle management
- **Audit Trail**: Complete history of all status updates and changes
- **Access Control**: Role-based permissions for admins, auditors, and contract owner
- **Query System**: Comprehensive read functions for breach and organization data

### Security Features
- Immutable breach records
- Multi-level access control
- Organization-specific admin permissions
- Authorized auditor system
- Input validation and error handling

## Contract Architecture

### Data Structures

**Organizations Map**
- `org-id` → Organization details (name, admin, registration date, active status)

**Breaches Map**
- `breach-id` → Breach details (organization, severity, affected users, date, description, status)

**Breach Updates Map**
- `{breach-id, update-index}` → Update history (timestamp, old status, new status, updated by)

### Constants

**Error Codes**
- `err-owner-only (u100)`: Action requires contract owner
- `err-not-authorized (u101)`: Insufficient permissions
- `err-org-exists (u102)`: Organization already registered
- `err-org-not-found (u103)`: Organization doesn't exist
- `err-breach-not-found (u104)`: Breach record not found
- `err-invalid-severity (u105)`: Invalid severity level
- `err-invalid-status (u106)`: Invalid status transition
- `err-org-inactive (u107)`: Organization is deactivated

**Severity Levels**
- `critical (u4)`: Immediate threat requiring urgent action
- `high (u3)`: Significant risk with major impact
- `medium (u2)`: Moderate risk requiring attention
- `low (u1)`: Minor risk with limited impact

**Status Levels**
1. `reported (u1)`: Initial breach notification
2. `investigating (u2)`: Under investigation
3. `mitigating (u3)`: Mitigation in progress
4. `resolved (u4)`: Issue resolved
5. `closed (u5)`: Case closed

## Deployment

### Prerequisites
- Stacks blockchain node or testnet access
- Clarity CLI or Clarinet for testing
- STX tokens for deployment

### Deploy Steps

\`\`\`bash
# Using Clarinet
clarinet contract deploy data-breach-notification

# Or using Stacks CLI
stx deploy_contract data-breach-notification data-breach-notification.clar
\`\`\`

## Usage Guide

### 1. Register an Organization

```clarity
(contract-call? .data-breach-notification register-organization 
  u1 
  "Acme Corporation" 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Parameters:**

- `org-id`: Unique identifier (uint)
- `name`: Organization name (string-ascii 100)
- `admin`: Principal address of organization admin


### 2. Report a Data Breach

```plaintext
(contract-call? .data-breach-notification report-breach 
  u1 
  u1 
  u4 
  u50000 
  "2024-01-15" 
  "Unauthorized access to customer database via SQL injection")
```

**Parameters:**

- `breach-id`: Unique breach identifier
- `org-id`: Organization reporting the breach
- `severity`: Severity level (1-4)
- `affected-users`: Number of users impacted
- `breach-date`: Date of breach occurrence
- `description`: Detailed description (string-ascii 500)


### 3. Update Breach Status

```plaintext
(contract-call? .data-breach-notification update-breach-status 
  u1 
  u2)
```

**Parameters:**

- `breach-id`: Breach to update
- `new-status`: New status level (1-5)


**Authorization:** Organization admin or authorized auditor

### 4. Add Authorized Auditor

```plaintext
(contract-call? .data-breach-notification add-auditor 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  true)
```

**Parameters:**

- `auditor`: Principal address
- `authorized`: Boolean (true to add, false to remove)


**Authorization:** Contract owner only

### 5. Query Functions

**Get Breach Details:**

```plaintext
(contract-call? .data-breach-notification get-breach u1)
```

**Get Organization Info:**

```plaintext
(contract-call? .data-breach-notification get-organization u1)
```

**Get Breach Update History:**

```plaintext
(contract-call? .data-breach-notification get-breach-update u1 u0)
```

**Check Update Count:**

```plaintext
(contract-call? .data-breach-notification get-breach-update-count u1)
```

## Access Control Matrix

| Function | Contract Owner | Org Admin | Auditor | Public
|-----|-----|-----|-----|-----
| register-organization | ✓ | ✗ | ✗ | ✗
| report-breach | ✗ | ✓ | ✗ | ✗
| update-breach-status | ✗ | ✓* | ✓ | ✗
| deactivate-organization | ✓ | ✗ | ✗ | ✗
| add-auditor | ✓ | ✗ | ✗ | ✗
| get-* (read functions) | ✓ | ✓ | ✓ | ✓


*Only for their own organization's breaches

## Best Practices

### For Organizations

1. Register your organization before reporting breaches
2. Use appropriate severity levels based on actual impact
3. Provide detailed, accurate descriptions
4. Update status promptly as investigation progresses
5. Keep admin credentials secure


### For Contract Owners

1. Carefully vet auditors before authorization
2. Monitor organization registrations
3. Maintain backup of contract deployment details
4. Regular security audits of contract interactions


### For Auditors

1. Only update statuses with proper investigation
2. Document reasons for status changes off-chain
3. Maintain independence and objectivity
4. Follow regulatory compliance requirements


## Compliance & Regulatory Considerations

This contract can help organizations comply with:

- **GDPR** (EU): Article 33 breach notification requirements
- **CCPA** (California): Data breach notification obligations
- **HIPAA** (Healthcare): Security breach reporting
- **SOX** (Financial): Internal control and disclosure requirements


**Note:** This contract provides technical infrastructure but does not replace legal compliance obligations. Consult legal counsel for regulatory requirements.

## Testing

### Unit Tests Example (Clarinet)

```plaintext
;; Test organization registration
(define-public (test-register-org)
  (let ((result (contract-call? .data-breach-notification 
                  register-organization u1 "Test Org" tx-sender)))
    (asserts! (is-ok result) (err u1))
    (ok true)))

;; Test breach reporting
(define-public (test-report-breach)
  (begin
    (try! (contract-call? .data-breach-notification 
            register-organization u1 "Test Org" tx-sender))
    (let ((result (contract-call? .data-breach-notification 
                    report-breach u1 u1 u3 u1000 "2024-01-01" "Test breach")))
      (asserts! (is-ok result) (err u2))
      (ok true))))
```

## Limitations

- Maximum 100 characters for organization names
- Maximum 500 characters for breach descriptions
- Maximum 50 characters for breach dates
- Status updates must follow logical progression
- No built-in notification system (implement off-chain)


## Future Enhancements

- Multi-signature approval for critical breaches
- Automated compliance report generation
- Integration with off-chain notification systems
- Breach severity auto-calculation based on parameters
- Time-based automatic status escalation
- Encrypted breach details with selective disclosure


## Security Considerations

1. **Immutability**: All breach records are permanent and cannot be deleted
2. **Privacy**: Consider data minimization - don't store PII on-chain
3. **Access Control**: Regularly review and update auditor permissions
4. **Front-running**: Status updates are public and visible before confirmation
5. **Gas Costs**: Large descriptions increase transaction costs
