// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.20;

import "./interface/IChainlinkOracle.sol";
import {
    SafeERC20Upgradeable,
    IERC20Upgradeable
} from "@openzeppelin/contracts-upgradeable/token/ERC20/utils/SafeERC20Upgradeable.sol";

import { IWETH9 } from "./interface/IWETH9.sol";

contract Vault {

    uint256 public number;
    uint256 public totalEthCollateral;
    uint256 public totalUSCDCollateral;
    
    IWETH9 WETH9;
    IERC20Upgradeable token;
    IChainlinkOracle aggregator;

    mapping (address => uint) ethCollteral;
    mapping (address => uint) usdcCollteral;

    constructor(address _token, IChainlinkOracle _aggregator, address _WETH9) {
        aggregator = _aggregator;
        WETH9 = IWETH9(_WETH9);
        token = IERC20Upgradeable(_token);
    }

    function deposit(uint256 _amount, bool _eth) external {
        if (_eth) {
            // aggregator.getPrice();
            uint256 wieghtAmount = _amount * 825;   // price of eth = 1000, taking 82.5% weight
            ethCollteral[msg.sender] += wieghtAmount;
            totalEthCollateral += wieghtAmount;
            WETH9.deposit{ value: wieghtAmount }();
        } else {
            usdcCollteral[msg.sender] += _amount;
            totalUSCDCollateral += _amount;
            SafeERC20Upgradeable.safeTransferFrom(IERC20Upgradeable(token), msg.sender, address(this), _amount);
        }
    }

    function withdraw(uint256 _ehtAmount, uint256 _usdcAmount) public {
        
    }
}
