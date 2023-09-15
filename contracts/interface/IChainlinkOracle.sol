// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.20;

interface IChainlinkOracle {
    function getPrice(address asset) external view returns (uint256);
}