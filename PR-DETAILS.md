## Overview

This PR introduces two complementary smart contracts that form the core of the Contextually-Appropriate-Overthinking-Orchestrator system on the Stacks blockchain.

## Contracts Added

### 1. Micro-Worry-Scheduling-Daemon (217 lines)
A smart contract that queues bite-sized anxieties into productive calendar slots. It provides a systematic approach to managing and tracking worries with priority levels and status management.

**Key Features:**
- Worry registration with customizable descriptions (up to 256 characters)
- Four priority levels: low, medium, high, and critical
- Four status states: pending, scheduled, in-progress, and resolved
- Time-based scheduling capabilities
- User-level statistics tracking (total worries, resolved count)
- Owner-based authorization for worry management

**Public Functions:**
- `register-worry` - Create a new worry with description and priority
- `schedule-worry` - Assign a time slot to a pending worry
- `update-worry-status` - Change worry status
- `resolve-worry` - Mark worry as resolved and track resolution time

**Read-Only Functions:**
- `get-worry-details` - Retrieve complete worry information
- `get-user-worry-count` - Get total worries for a user
- `get-user-resolved-count` - Get resolved worries for a user
- `get-total-worries` - System-wide worry count
- `get-total-resolved` - System-wide resolution count

### 2. Catastrophe-Simulation-Sandbox (295 lines)
A smart contract that safely runs worst-case scenarios to pre-exhaust panic. It enables users to model catastrophic situations, run simulations, and track panic reduction metrics.

**Key Features:**
- Scenario creation with detailed descriptions (up to 512 characters)
- Four impact levels: minimal, moderate, severe, and catastrophic
- Simulation lifecycle management (created, running, completed, archived)
- Dynamic panic level calculation and reduction
- Detailed simulation result tracking with outcomes and lessons learned
- User-level panic exhaustion metrics

**Public Functions:**
- `create-scenario` - Define a new catastrophe scenario with impact level
- `run-simulation` - Execute a simulation with outcome and lessons
- `complete-scenario` - Mark scenario simulation as complete
- `archive-scenario` - Archive completed scenarios
- `update-panic-level` - Manually adjust panic levels

**Read-Only Functions:**
- `get-scenario-details` - Retrieve scenario information
- `get-simulation-result` - Get specific simulation run results
- `get-user-scenario-count` - Count scenarios per user
- `get-user-panic-exhausted` - Total panic reduction per user
- `get-total-scenarios` - System-wide scenario count
- `get-total-simulations` - Total simulations run
- `get-total-panic-exhausted` - Global panic reduction metric

## Technical Implementation

### Data Structures
Both contracts utilize:
- **Maps** for efficient data storage and retrieval
- **Data variables** for global counters and metrics
- **Optional types** for timestamp tracking
- **Principal-based ownership** for authorization

### Security & Validation
- Input validation for priority levels and impact ratings
- Owner verification on all mutation operations
- Status validation to prevent invalid state transitions
- Error constants for clear failure reporting

### Panic Reduction Algorithm
The Catastrophe-Simulation-Sandbox implements a panic reduction calculation:
```
panic_reduction = (panic_level × 10 / 100) + (impact_level × 5)
```
This algorithm reduces panic levels dynamically based on impact severity and current panic state.

## Testing
- Contracts validated with `clarinet check` ✓
- All syntax checks passed
- Test scaffolds generated for both contracts
- Ready for comprehensive unit testing

## Changes Summary
- Added `micro-worry-scheduling-daemon.clar` (217 lines)
- Added `catastrophe-simulation-sandbox.clar` (295 lines)
- Updated `Clarinet.toml` with contract configurations
- Generated TypeScript test files for both contracts

## Benefits
1. **Systematic Anxiety Management** - Structured approach to handling worries
2. **Proactive Risk Assessment** - Pre-simulate problems before they occur
3. **Measurable Outcomes** - Track worry resolution and panic reduction
4. **User Ownership** - Full control over personal data and scenarios
5. **Transparent Operations** - All actions recorded on-chain

## Future Enhancements
- Cross-contract interactions between worries and scenarios
- Advanced analytics and reporting functions
- Time-based automatic worry escalation
- Collaborative scenario simulation
- Integration with external calendar systems

---

**Lines of Code:** 512 total (217 + 295)  
**Test Coverage:** Scaffolds ready  
**Security:** Owner-based access control implemented  
**Status:** Ready for review and testing
