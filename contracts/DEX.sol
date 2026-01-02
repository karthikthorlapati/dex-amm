// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract DEX is ReentrancyGuard {
    // State variables
    address public tokenA;
    address public tokenB;
    uint256 public reserveA;
    uint256 public reserveB;
    uint256 public totalLiquidity;
    mapping(address => uint256) public liquidity;

    // Events
    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 liquidityMinted);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 liquidityBurned);
    event Swap(address indexed trader, address indexed tokenIn, address indexed tokenOut, uint256 amountIn, uint256 amountOut);

    constructor(address _tokenA, address _tokenB) {
        tokenA = _tokenA;
        tokenB = _tokenB;
    }

    /// @notice Add liquidity to the pool
    function addLiquidity(uint256 amountA, uint256 amountB) external nonReentrant returns (uint256 liquidityMinted) {
        require(amountA > 0 && amountB > 0, "Amounts must be > 0");

        // Transfer tokens from user to contract
        IERC20(tokenA).transferFrom(msg.sender, address(this), amountA);
        IERC20(tokenB).transferFrom(msg.sender, address(this), amountB);

        if (totalLiquidity == 0) {
            // Initial liquidity
            liquidityMinted = sqrt(amountA * amountB);
        } else {
            // Subsequent liquidity - enforce ratio
            // We calculate the liquidity based on the minimum ratio provided to prevent manipulation
            // L = min((amountA * total) / reserveA, (amountB * total) / reserveB)
            uint256 liqA = (amountA * totalLiquidity) / reserveA;
            uint256 liqB = (amountB * totalLiquidity) / reserveB;
            liquidityMinted = liqA < liqB ? liqA : liqB;
        }

        require(liquidityMinted > 0, "Insufficient liquidity minted");

        // Mint LP tokens
        liquidity[msg.sender] += liquidityMinted;
        totalLiquidity += liquidityMinted;

        // Update reserves
        reserveA += amountA;
        reserveB += amountB;

        emit LiquidityAdded(msg.sender, amountA, amountB, liquidityMinted);
    }

    /// @notice Remove liquidity from the pool
    function removeLiquidity(uint256 liquidityAmount) external nonReentrant returns (uint256 amountA, uint256 amountB) {
        require(liquidityAmount > 0, "Amount must be > 0");
        require(liquidity[msg.sender] >= liquidityAmount, "Insufficient liquidity balance");

        // Calculate proportional amounts
        amountA = (liquidityAmount * reserveA) / totalLiquidity;
        amountB = (liquidityAmount * reserveB) / totalLiquidity;

        // Burn LP tokens
        liquidity[msg.sender] -= liquidityAmount;
        totalLiquidity -= liquidityAmount;

        // Update reserves
        reserveA -= amountA;
        reserveB -= amountB;

        // Transfer tokens back to user
        IERC20(tokenA).transfer(msg.sender, amountA);
        IERC20(tokenB).transfer(msg.sender, amountB);

        emit LiquidityRemoved(msg.sender, amountA, amountB, liquidityAmount);
    }

    /// @notice Swap token A for token B
    function swapAForB(uint256 amountAIn) external nonReentrant returns (uint256 amountBOut) {
        require(amountAIn > 0, "Amount must be > 0");
        
        uint256 amountAInWithFee = amountAIn * 997;
        uint256 numerator = amountAInWithFee * reserveB;
        uint256 denominator = (reserveA * 1000) + amountAInWithFee;
        amountBOut = numerator / denominator;

        require(amountBOut > 0, "Insufficient output amount");
        require(amountBOut < reserveB, "Insufficient liquidity");

        // Transfer Token A in
        IERC20(tokenA).transferFrom(msg.sender, address(this), amountAIn);
        
        // Update reserves
        reserveA += amountAIn;
        reserveB -= amountBOut;

        // Transfer Token B out
        IERC20(tokenB).transfer(msg.sender, amountBOut);

        emit Swap(msg.sender, tokenA, tokenB, amountAIn, amountBOut);
    }

    /// @notice Swap token B for token A
    function swapBForA(uint256 amountBIn) external nonReentrant returns (uint256 amountAOut) {
        require(amountBIn > 0, "Amount must be > 0");

        uint256 amountBInWithFee = amountBIn * 997;
        uint256 numerator = amountBInWithFee * reserveA;
        uint256 denominator = (reserveB * 1000) + amountBInWithFee;
        amountAOut = numerator / denominator;

        require(amountAOut > 0, "Insufficient output amount");
        require(amountAOut < reserveA, "Insufficient liquidity");

        // Transfer Token B in
        IERC20(tokenB).transferFrom(msg.sender, address(this), amountBIn);

        // Update reserves
        reserveB += amountBIn;
        reserveA -= amountAOut;

        // Transfer Token A out
        IERC20(tokenA).transfer(msg.sender, amountAOut);

        emit Swap(msg.sender, tokenB, tokenA, amountBIn, amountAOut);
    }

    /// @notice Get current price of token A in terms of token B
    function getPrice() external view returns (uint256 price) {
        require(reserveA > 0 && reserveB > 0, "Reserves must be > 0");
        // Returns price with 18 decimals precision if needed, but simplified:
        // Price of A = Reserve B / Reserve A
        // Using 1e18 precision for better representation
        return (reserveB * 1e18) / reserveA;
    }

    /// @notice Get current reserves
    function getReserves() external view returns (uint256 _reserveA, uint256 _reserveB) {
        return (reserveA, reserveB);
    }

    /// @notice Calculate amount of token B received for given amount of token A
    function getAmountOut(uint256 amountAIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256 amountBOut) {
        require(amountAIn > 0, "Amount must be > 0");
        require(reserveIn > 0 && reserveOut > 0, "Reserves must be > 0");
        
        uint256 amountInWithFee = amountAIn * 997;
        uint256 numerator = amountInWithFee * reserveOut;
        uint256 denominator = (reserveIn * 1000) + amountInWithFee;
        
        return numerator / denominator;
    }

    // Internal helper for square root (Babylonian method)
    function sqrt(uint y) internal pure returns (uint z) {
        if (y > 3) {
            z = y;
            uint x = y / 2 + 1;
            while (x < z) {
                z = x;
                x = (y / x + x) / 2;
            }
        } else if (y != 0) {
            z = 1;
        }
    }
}