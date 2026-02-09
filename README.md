A decentralized system for recording and managing student attendance and academic performance on the blockchain, providing transparent, tamper-proof records for educational institutions.

## Overview

School Attendance Chain leverages blockchain technology to create permanent, verifiable records of student attendance and academic achievements. This system eliminates paper-based tracking, prevents data manipulation, and provides students, parents, and administrators with reliable access to educational records.

## Core Functionality

### Attendance Tracking
- Record daily student presence with timestamps
- Mark absences with optional justification codes
- Track late arrivals and early departures
- Generate attendance statistics per student
- Calculate attendance rates over configurable periods

### Academic Performance
- Store grades for courses and assignments
- Record test scores and examination results
- Track GPA calculations
- Maintain semester and annual performance data
- Support weighted grading systems

### Administrative Controls
- Role-based access for teachers and administrators
- School registration and management
- Student enrollment and profile management
- Course creation and assignment
- Bulk operations for efficiency

## Technical Architecture

The smart contract maintains separate data structures for:
- School profiles and administrative accounts
- Student records and enrollment status
- Attendance logs with detailed metadata
- Academic records linked to courses
- Authorization and permission management

All records are immutable once written, ensuring data integrity and creating a permanent audit trail.

## Use Cases

- **Schools**: Track attendance and grades across multiple classes
- **Parents**: Verify their children's attendance and academic standing
- **Students**: Access their own educational records
- **Auditors**: Review attendance patterns for compliance
- **Transfer Institutions**: Verify academic history

## Security Model

- Multi-level authorization system
- Principal-based identity verification
- Read permissions for record privacy
- Administrative override capabilities
- Immutable historical records

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Configuration

Edit `Clarinet.toml` to adjust network settings and deployment parameters.

## Project Structure

```
school-attendance-chain/
├── contracts/          # Smart contract files
├── tests/             # Contract test suites
├── settings/          # Network configurations
├── docs/              # Project documentation
└── Clarinet.toml      # Project configuration
```

## License

MIT License - Educational purposes
