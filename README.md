# Kitchen Equipment Rental and Catering Supplies System

A comprehensive Clarity smart contract system for managing kitchen equipment rentals, catering supplies, and event coordination.

## System Overview

This system provides a decentralized platform for kitchen equipment rental and catering supply management, featuring:

- **Equipment Management**: Track availability, specifications, and condition of rental equipment
- **Reservation System**: Coordinate bookings with conflict prevention and automated scheduling
- **Maintenance Tracking**: Monitor cleaning schedules, maintenance history, and equipment condition
- **Pricing Engine**: Transparent, dynamic pricing based on equipment type, duration, and demand
- **Damage Assessment**: Fair damage evaluation and security deposit management
- **Delivery Coordination**: Manage pickup and delivery logistics for events
- **Multi-Service Support**: Serve both commercial kitchens and home bakers

## Smart Contracts

### 1. Equipment Registry (`equipment-registry.clar`)
- Manages equipment inventory and specifications
- Tracks equipment condition and availability status
- Handles equipment categorization and pricing tiers

### 2. Reservation Manager (`reservation-manager.clar`)
- Processes booking requests and prevents conflicts
- Manages reservation lifecycle (pending, confirmed, active, completed)
- Handles cancellations and modifications

### 3. Maintenance Tracker (`maintenance-tracker.clar`)
- Schedules and tracks cleaning and maintenance activities
- Maintains equipment condition history
- Manages maintenance personnel assignments

### 4. Pricing Engine (`pricing-engine.clar`)
- Calculates rental costs based on multiple factors
- Manages dynamic pricing and promotional rates
- Handles security deposits and damage assessments

### 5. Delivery Coordinator (`delivery-coordinator.clar`)
- Manages delivery and pickup scheduling
- Tracks delivery personnel and vehicle assignments
- Handles delivery confirmations and logistics

## Key Features

- **Conflict-Free Scheduling**: Prevents double-booking through smart contract validation
- **Transparent Pricing**: All pricing logic is on-chain and auditable
- **Condition Tracking**: Comprehensive equipment condition monitoring
- **Automated Workflows**: Smart contract automation for common processes
- **Multi-User Support**: Designed for commercial and residential customers

## Getting Started

1. Install dependencies: `npm install`
2. Run tests: `npm test`
3. Deploy contracts: `clarinet deploy`

## Testing

The system includes comprehensive tests using Vitest to ensure contract reliability and security.

## Architecture

The contracts are designed with separation of concerns, allowing for modular upgrades and maintenance while ensuring data integrity across the system.
