// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.20;

import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";
import { IWETH9 } from "./interface/IWETH9.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract Vault is ERC20 {

    uint256 public number;
    uint256 public totalEthCollateral;
    uint256 public totalUSDTCollateral;
    uint256 public totalBtcCollateral;
    
    IWETH9 WETH9;
    IERC20 usdttoken;
    IERC20 btcToken;
    AggregatorV3Interface constant internal PriceFeedETH = AggregatorV3Interface(0x694AA1769357215DE4FAC081bf1f309aDC325306);
    AggregatorV3Interface constant internal PriceFeedBTC = AggregatorV3Interface(0x1b44F3514812d835EB1BDB0acB33d3fA3351Ee43);

    struct UserInfo {
        uint256 averageDepositEthPrice;
        uint256 depositEthAmount;
        uint256 averageDepositBtcPrice;
        uint256 depositBtcAmount;
        uint256 depositUsdtAmount;
    }

    enum AssetType {
        Eth,
        Btc,
        Usdt
    }

    mapping (address => UserInfo) user;

    constructor(address _usdttoken, address _WETH9, address _btcToken) ERC20("MyToken", "MTK") {
        WETH9 = IWETH9(_WETH9);
        usdttoken = IERC20(_usdttoken);
        btcToken = IERC20(_btcToken);
    }

    function deposit(uint256 _amount) external returns (uint256) {
        return _depositFrom(_amount, 1, usdttoken, AssetType.Usdt);
    }

    function depositEth(uint256 _amount) external returns(uint256){
        uint256 ethPrice = _getPrice(PriceFeedETH);
        return _depositFrom(_amount, ethPrice, usdttoken, AssetType.Eth);
    }

    function depositBtc(uint256 _amount) external returns(uint256){
        uint256 btcPrice = _getPrice(PriceFeedBTC);
        return _depositFrom(_amount, btcPrice, btcToken, AssetType.Btc);
    }

    function withdraw(uint256 _amount, AssetType asset) external {
        uint256 _totalliquidity = _totalLiquidity();
        UserInfo storage users = user[msg.sender];
        
        if (asset == AssetType.Eth) {
            uint256 assetAmount = _lpToAsset(_amount, _totalliquidity, users.averageDepositEthPrice);
            WETH9.withdraw(assetAmount);
            users.depositEthAmount -= assetAmount;
            totalEthCollateral -= assetAmount;
        }
        else if (asset == AssetType.Btc) {
            uint256 assetAmount = _lpToAsset(_amount, _totalliquidity, users.averageDepositBtcPrice);
            users.depositBtcAmount -= assetAmount;
            btcToken.transfer(msg.sender, assetAmount);
            totalBtcCollateral -= assetAmount;
        }
        else {
            uint256 assetAmount = _lpToAsset(_amount, _totalliquidity, 1);
            users.depositUsdtAmount -= assetAmount;
            usdttoken.transfer(msg.sender, assetAmount);
            totalUSDTCollateral -= assetAmount;
        }
        
        _burn(msg.sender, _amount);
    }

    function _depositFrom(uint256 _amount, uint256 _price, IERC20 _token, AssetType asset) internal returns (uint256 mintAmount) {
        uint256 _totalliquidity = _totalLiquidity();
        mintAmount = _amount * _price / _totalliquidity;
        UserInfo storage users = user[msg.sender];
        
        if (asset == AssetType.Eth) {
            users.averageDepositEthPrice = _calculateAveragePrice(users.averageDepositEthPrice, users.depositEthAmount, _amount, _price);
            users.depositEthAmount += _amount;
            totalEthCollateral += _amount;
            WETH9.deposit{ value: _amount }();
        }
        else if (asset == AssetType.Btc) {
            users.depositBtcAmount += _amount;
            totalBtcCollateral += _amount;
            users.averageDepositBtcPrice = _calculateAveragePrice(users.averageDepositBtcPrice, users.depositBtcAmount, _amount, _price);
            _token.transferFrom(msg.sender, address(this), _amount);
        }
        else {
            users.depositUsdtAmount += _amount;
            totalUSDTCollateral += _amount;
            _token.transferFrom(msg.sender, address(this), _amount);
        }
        
        _mint(msg.sender, mintAmount);
    }

    function _lpToAsset(uint256 _amount, uint256 _totalliquidity, uint256 averageDepositPrice) internal pure returns(uint256 assetAmount) {
        assetAmount = _amount * _totalliquidity / averageDepositPrice;
    }

    function _calculateAveragePrice(uint256 averageDepositPrice, uint256 depositAmount, uint256 _amount, uint256 _price) internal pure returns(uint256) {
        return (averageDepositPrice * depositAmount + _amount * _price) / (depositAmount + _amount);
    }

    function _getPrice(AggregatorV3Interface priceFeed) internal view returns (uint256) {
        (, int price,,,) = priceFeed.latestRoundData();
        return uint256(price);
    }

    function _totalLiquidity() internal view returns(uint256) {
        uint256 ethPrice = _getPrice(PriceFeedETH);
        uint256 btcPrice = _getPrice(PriceFeedBTC);
        return (totalEthCollateral * ethPrice + totalBtcCollateral * btcPrice + totalUSDTCollateral);
    }
}