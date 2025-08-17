# HourX - Decentralized Project Task Management

HourX is a smart contract built on the Stacks blockchain that provides a decentralized project and task management system. It allows project leads to create projects, assign work hours, and manage developer access in a transparent and immutable way.

## Features

- **Decentralized Project Management**: Create and manage projects on the blockchain
- **Hour-based Task Assignment**: Track work allocation with hour limits
- **Developer Authorization**: Control who can work on projects and their hour limits
- **Project Lead Controls**: Full project management capabilities for project creators
- **System-wide Admin Controls**: Emergency lock/unlock functionality
- **Transparent Tracking**: All project data and assignments are publicly verifiable

## Architecture

The contract uses three main data structures:

1. **Projects**: Core project information including lead, hours, and status
2. **Developer Projects**: Aggregate statistics for each developer
3. **Task Assignments**: Individual developer permissions per project

## Getting Started

### Prerequisites

- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for transaction fees
- Access to a Stacks blockchain node or testnet

### Deployment

Deploy the contract to the Stacks blockchain using your preferred deployment method:

```bash
# Using Clarinet (recommended for development)
clarinet deploy

# Or deploy directly to testnet/mainnet
stx deploy_contract taskflow taskflow.clar
```

## Contract Functions

### Public Functions

#### Project Management

**`launch-project`**
```clarity
(launch-project (project-name (string-ascii 64)) (total-hours uint))
```
- Creates a new project with specified name and total hour capacity
- Only available when system is not locked
- Returns the new project ID
- Automatically sets the caller as project lead

**`close-project`**
```clarity
(close-project (project-id uint))
```
- Closes an existing project (sets running to false)
- Only the project lead can close their projects
- Prevents further work assignments

#### Work Assignment

**`assign-work`**
```clarity
(assign-work (project-id uint) (work-hours uint))
```
- Assigns work hours to a project
- Can be called by project lead or authorized developers
- Must not exceed project's total hour capacity
- Only works on running projects

#### Developer Management

**`authorize-developer`**
```clarity
(authorize-developer (project-id uint) (developer principal) (hour-limit uint))
```
- Authorizes a developer to work on a project
- Sets maximum hours the developer can assign
- Only project lead can authorize developers

**`remove-developer`**
```clarity
(remove-developer (project-id uint) (developer principal))
```
- Removes developer authorization from a project
- Only project lead can remove developers

#### System Administration

**`lock-system`** / **`unlock-system`**
```clarity
(lock-system)
(unlock-system)
```
- Emergency functions to lock/unlock the entire system
- Only the original contract deployer can use these functions
- When locked, no new projects can be created or work assigned

### Read-Only Functions

**`get-project`**
```clarity
(get-project (project-id uint))
```
- Returns complete project information
- Returns `none` if project doesn't exist

**`get-developer-stats`**
```clarity
(get-developer-stats (developer principal))
```
- Returns aggregate statistics for a developer
- Shows total projects and hours assigned

**`get-assignment`**
```clarity
(get-assignment (project-id uint) (developer principal))
```
- Returns assignment details for a developer on a specific project
- Shows authorization status and hour limits

**`get-total-projects`**
```clarity
(get-total-projects)
```
- Returns the total number of projects created

**`is-system-locked`**
```clarity
(is-system-locked)
```
- Returns current system lock status

**`is-project-manager`**
```clarity
(is-project-manager (user principal))
```
- Checks if a user is the system administrator

## Data Structures

### Project Structure
```clarity
{
  lead: principal,              ; Project lead address
  project-name: (string-ascii 64), ; Project name (max 64 chars)
  total-hours: uint,            ; Total hour capacity
  assigned-hours: uint,         ; Currently assigned hours
  launched-at: uint,            ; Block height when created
  running: bool                 ; Project status
}
```

### Developer Stats
```clarity
{
  project-count: uint,          ; Number of projects involved in
  total-hours-assigned: uint    ; Total hours across all projects
}
```

### Task Assignment
```clarity
{
  can-work: bool,               ; Authorization status
  hour-limit: uint              ; Maximum hours can assign
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-manager-only` | Only system manager can perform this action |
| u101 | `err-project-missing` | Project does not exist |
| u102 | `err-insufficient-capacity` | Not enough remaining hours in project |
| u103 | `err-invalid-hours` | Invalid hour amount (must be > 0) |
| u104 | `err-project-exists` | Project already exists |
| u105 | `err-access-denied` | User not authorized for this action |
| u106 | System locked | System is currently locked |
| u107 | Invalid name length | Project name exceeds 64 characters |
| u108 | Project not running | Cannot assign work to closed project |

## Usage Examples

### Creating a Project
```clarity
;; Create a new project with 100 total hours
(contract-call? .taskflow launch-project "My Web App" u100)
;; Returns: (ok u1) - project ID 1
```

### Authorizing a Developer
```clarity
;; Authorize developer with 20-hour limit on project 1
(contract-call? .taskflow authorize-developer u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u20)
;; Returns: (ok true)
```

### Assigning Work
```clarity
;; Assign 15 hours of work to project 1
(contract-call? .taskflow assign-work u1 u15)
;; Returns: (ok true)
```

### Checking Project Status
```clarity
;; Get project information
(contract-call? .taskflow get-project u1)
;; Returns project details or none
```

## Security Considerations

1. **Access Control**: Only project leads can manage their projects
2. **Capacity Limits**: Work assignments cannot exceed project capacity
3. **System Locks**: Administrator can halt all operations in emergencies
4. **Immutable Records**: All assignments and project data are permanently recorded
5. **Principal Verification**: All actions are tied to verified blockchain addresses

## Best Practices

- **Project Planning**: Set realistic total hours when creating projects
- **Developer Limits**: Set appropriate hour limits for each developer
- **Regular Monitoring**: Check project status and capacity regularly
- **Emergency Procedures**: Understand system lock functionality for crisis management

## Limitations

- Project names are limited to 64 ASCII characters
- Hours must be positive integers
- No built-in payment or token distribution system
- No project modification after creation (except closing)
- No work hour reduction functionality

## Contributing

To contribute to TaskFlow:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Submit a pull request with detailed description