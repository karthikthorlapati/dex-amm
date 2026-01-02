# DEX AMM Project

## Overview
This project implements a simplified Decentralized Exchange (DEX) using an Automated Market Maker (AMM) model inspired by Uniswap V2. It allows users to provide liquidity to earn fees and swap ERC-20 tokens trustlessly using the constant product formula.

## Features
- **Liquidity Provision:** Users can deposit Token A and Token B to mint LP tokens.
- **Liquidity Removal:** LP tokens can be burned to withdraw proportional shares of the pool.
- **Token Swaps:** Direct trading between Token A and Token B.
- **Automated Pricing:** Prices are determined by the ratio of reserves ($x \cdot y = k$).
- **Trading Fees:** A 0.3% fee is applied to every trade, distributing value to liquidity providers.

## Architecture
The project consists of a main `DEX.sol` smart contract that holds the state (reserves, liquidity mappings) and executes logic. A `MockERC20.sol` is provided to simulate tokens for testing.
- **State Management:** Integrated LP token logic uses a mapping rather than a separate contract to reduce complexity.
- **Math:** Custom `sqrt` function and `SafeMath` principles (via Solidity 0.8+) ensure arithmetic safety.

## Mathematical Implementation

### Constant Product Formula
The core invariant is $x \cdot y = k$. When swapping:
1. Input amount is reduced by the fee (0.3%).
2. The new reserve of the input token is calculated.
3. The output amount is calculated such that the new $k$ is $\geq$ old $k$.

### Fee Calculation
Fees are calculated by multiplying the input amount by 997 and dividing by 1000 (0.3% deduction).
$$Amount_{in\_adjusted} = Amount_{in} \times 997$$
$$Numerator = Amount_{in\_adjusted} \times Reserve_{out}$$
$$Denominator = (Reserve_{in} \times 1000) + Amount_{in\_adjusted}$$

### LP Token Minting
- **Initial:** $$S_{minted} = \sqrt{Amount_A \cdot Amount_B}$$
- **Subsequent:** $$S_{minted} = \min \left( \frac{Amount_A \cdot TotalSupply}{Reserve_A}, \frac{Amount_B \cdot TotalSupply}{Reserve_B} \right)$$

## Setup Instructions

### Prerequisites
- Docker and Docker Compose
- Git

### Installation
1. Clone the repository:
   ```bash
   git clone <your-repo-url>
   cd dex-amm