
## Overview

This smart contract provides a decentralized platform for local governments to manage and display their financial activities. Citizens can view budget allocations, project progress, and actual spending in real-time, ensuring accountability and trust in municipal operations.

## Features

### Budget Management
- Create annual budgets with multiple departments
- Allocate funds to specific categories
- Track remaining balances automatically
- Support for budget amendments and revisions

### Project Tracking
- Register municipal projects with detailed information
- Link projects to budget allocations
- Monitor project status (proposed, approved, in-progress, completed, cancelled)
- Record actual costs against budgeted amounts

### Spending Records
- Log all municipal expenditures
- Categorize spending by department and project
- Attach vendor and transaction details
- Maintain immutable spending history

### Reporting & Transparency
- Query budgets by fiscal year and department
- View all projects with their financial status
- Track total spending across categories
- Public access to all financial data

## Contract Functions

### Administrative Functions
- `initialize-governance`: Set up governance parameters
- `add-authorized-official`: Grant authorization to municipal officials
- `remove-authorized-official`: Revoke official authorization
- `update-municipality-info`: Modify municipality details

### Budget Functions
- `create-budget`: Establish a new fiscal year budget
- `update-budget-allocation`: Adjust department allocations
- `get-budget-details`: Retrieve budget information
- `get-budget-balance`: Check remaining funds

### Project Functions
- `register-project`: Create a new municipal project
- `update-project-status`: Change project state
- `record-project-expense`: Log project costs
- `get-project-details`: View project information
- `get-projects-by-department`: List departmental projects

### Spending Functions
- `record-spending`: Document an expenditure
- `get-spending-record`: Retrieve spending details
- `get-total-spending`: Calculate total expenditures
- `get-department-spending`: Sum departmental costs

## Data Structures

### Budget
- Fiscal year identifier
- Total allocated amount
- Department breakdowns
- Creation timestamp
- Last updated timestamp

### Project
- Unique project identifier
- Department assignment
- Budgeted amount
- Actual spending
- Timeline (start/end dates)
- Current status
- Project description

### Spending Record
- Transaction identifier
- Amount spent
- Department and project references
- Vendor information
- Payment date
- Description and category

## Usage

### For Municipal Officials
1. Initialize the governance system
2. Create annual budgets for each department
3. Register upcoming projects
4. Record all expenditures as they occur
5. Update project statuses regularly

### For Citizens
1. Query budgets to see allocations
2. Monitor project progress
3. Review spending records
4. Compare budgeted vs actual costs

## Security

- Only authorized municipal officials can create budgets and record spending
- All financial data is immutable once recorded
- Principal-based authentication for administrative actions
- Public read access for transparency

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or trait implementations
- Gas-optimized for municipal-scale operations

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License - Open source for public benefit
