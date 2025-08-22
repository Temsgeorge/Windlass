# Windlass - Port Operations Management Smart Contract

Windlass is a comprehensive smart contract built on the Stacks blockchain using Clarity that manages port operations, cargo handling, and maritime logistics infrastructure. Named after the maritime mechanism used for raising anchors and handling heavy cargo, Windlass provides a complete solution for port authorities, shipping companies, and logistics operators.

## Overview

Windlass serves as a digital port management system that coordinates berth assignments, equipment allocation, cargo operations, and operator certifications. The contract ensures efficient port operations through automated scheduling, resource management, and cost calculation while maintaining security and transparency through blockchain technology.

## Core Features

### Port Operations Management
- Schedule loading and unloading operations
- Track operation progress from scheduled to completed
- Support for multiple cargo types including containers, breakbulk, bulk dry/liquid, vehicles, and hazardous materials
- Automated cost calculation based on operation complexity, duration, and cargo quantity
- Real-time status updates and operation tracking

### Berth Management
- Register and configure port berths with specifications
- Track berth occupancy and vessel assignments
- Set berth-specific rates and capabilities
- Manage berth availability and scheduling conflicts
- Support for various vessel types and sizes

### Equipment Management
- Register port equipment including cranes, forklifts, reach stackers, and terminal tractors
- Track equipment availability and current assignments
- Schedule maintenance and manage equipment downtime
- Monitor equipment utilization and operational hours
- Automated equipment reservation and release

### Storage Management
- Configure storage areas with capacity and type specifications
- Track storage utilization and available space
- Support for climate-controlled and secure storage areas
- Manage storage costs and billing for cargo owners
- Handle multiple cargo types in specialized storage zones

### Operator Authorization
- Certify and authorize port operators
- Track operator specializations and certification levels
- Monitor operator performance and success rates
- Manage operator availability and hourly rates
- Maintain operator statistics and operational history

## Contract Architecture

### Data Structures

**Port Operations**
- Operation scheduling and tracking
- Cargo details and requirements
- Equipment assignments and operator allocation
- Cost calculation and payment processing
- Status monitoring and completion tracking

**Berths**
- Physical berth specifications and capabilities
- Occupancy status and vessel assignments
- Rate management and billing configuration
- Location coordinates and special features

**Equipment**
- Equipment specifications and capabilities
- Availability status and maintenance scheduling
- Current operation assignments
- Performance tracking and utilization metrics

**Storage Areas**
- Storage capacity and type configurations
- Cargo type restrictions and security levels
- Climate control and special handling capabilities
- Utilization tracking and billing management

**Authorized Operators**
- Operator credentials and certifications
- Specialization areas and skill levels
- Performance metrics and success rates
- Availability status and rate management

### Key Functions

#### Scheduling Operations
```clarity
(schedule-port-operation vessel-id berth-id operation-type cargo-type 
                       cargo-quantity cargo-description scheduled-start 
                       scheduled-end equipment-needed special-requirements)
```

#### Managing Operations
```clarity
(start-operation operation-id)
(complete-operation operation-id)
(emergency-cancel-operation operation-id)
```

#### Resource Management
```clarity
(register-berth berth-name berth-type max-vessel-length max-draft 
               available-equipment hourly-rate location-coordinates 
               special-capabilities)
               
(register-equipment equipment-name equipment-type capacity hourly-rate 
                   operator-required location specifications)
                   
(register-storage-area area-name area-type total-capacity cargo-types-allowed 
                      daily-rate-per-unit climate-controlled security-level location)
```

#### Operator Management
```clarity
(authorize-operator operator operator-name specializations 
                   certification-level hourly-rate)
```

## Operation Types

- **Loading (0)** - Loading cargo onto vessels
- **Unloading (1)** - Unloading cargo from vessels
- **Container Move (2)** - Moving containers within the port
- **Inspection (3)** - Cargo inspection operations
- **Maintenance (4)** - Equipment or infrastructure maintenance
- **Storage (5)** - Cargo storage operations

## Cargo Types

- **Container (0)** - Standardized shipping containers
- **Breakbulk (1)** - Non-containerized general cargo
- **Bulk Dry (2)** - Loose dry commodities like grain or coal
- **Bulk Liquid (3)** - Liquid commodities like oil or chemicals
- **Vehicle (4)** - Cars, trucks, and other vehicles
- **Hazardous (5)** - Dangerous goods requiring special handling

## Equipment Types

- **Crane (0)** - Container and cargo cranes
- **Forklift (1)** - Standard warehouse forklifts
- **Reach Stacker (2)** - Container reach stackers
- **Terminal Tractor (3)** - Port terminal tractors
- **Container Handler (4)** - Specialized container handling equipment

## Security Features

### Access Control
- Owner-only administrative functions
- Operator authorization system with certification requirements
- Multi-level permission checking for sensitive operations
- Secure payment processing with upfront cost collection

### Resource Protection
- Comprehensive availability checking before reservations
- Automatic conflict resolution for scheduling
- Equipment and berth collision prevention
- Capacity management with overflow protection

### Financial Security
- Automated cost calculation and collection
- Secure fund transfers using STX tokens
- Automatic refunds for cancelled operations
- Revenue tracking and audit trails

### Data Integrity
- Immutable operation records with timestamp tracking
- Comprehensive validation for all input parameters
- Atomic state changes to prevent inconsistencies
- Error handling with descriptive error codes

## Cost Structure

### Base Operation Fee
- Configurable base fee for all operations
- Multipliers based on operation type complexity
- Scaling factors for cargo quantity and duration
- Equipment and berth hourly rates

### Calculation Formula
```
Total Cost = Base Fee × Operation Multiplier × Quantity Factor × Duration Factor + Equipment Costs + Berth Costs
```

## Integration Capabilities

Windlass is designed to integrate seamlessly with other maritime and logistics smart contracts, particularly the ShipStream contract for end-to-end supply chain management. The contract provides comprehensive read-only functions for external system integration and real-time data access.

### API Functions
- Operation status queries
- Resource availability checking
- Cost estimation and calculation
- Performance metrics and statistics
- Historical data access

## Deployment

Deploy the contract using Clarinet or directly to the Stacks blockchain. The contract owner is automatically set to the deploying principal and has administrative privileges for system configuration.

### Configuration Steps
1. Deploy the Windlass contract
2. Register berths using `register-berth`
3. Register equipment using `register-equipment`
4. Set up storage areas using `register-storage-area`
5. Authorize operators using `authorize-operator`
6. Configure operation fees using `set-base-operation-fee`

## Usage Examples

### Scheduling a Container Unloading Operation
```clarity
(contract-call? .windlass schedule-port-operation 
  "VESSEL-12345" u1 u1 u0 u50 "50 containers from Shanghai"
  u1000 u1008 (list u1 u2) "Hazmat containers require special handling")
```

### Starting an Operation
```clarity
(contract-call? .windlass start-operation u1)
```

### Completing an Operation
```clarity
(contract-call? .windlass complete-operation u1)
```

### Checking Berth Status
```clarity
(contract-call? .windlass check-berth-occupancy u1)
```

## Administrative Functions

### System Configuration
- Set base operation fees
- Emergency operation cancellation
- Equipment maintenance scheduling
- Resource allocation management

### Monitoring and Analytics
- Operation performance tracking
- Resource utilization metrics
- Revenue and cost analysis
- Operator performance evaluation

## Smart Contract Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX for payments
- **License**: Open source
- **Version**: 1.0.0

