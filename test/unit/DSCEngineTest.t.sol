//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {DeployDSC} from "../../script/DeployDSC.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";

contract DSCEngineTest is Test {
    DecentralizedStableCoin dsc;
    DSCEngine engine;
    DeployDSC deployer;
    HelperConfig config;

    address wethPriceFeed;
    address wbtcPriceFeed;
    address weth;
    address wbtc;
    uint256 deployerKey;

    address user = makeAddr("user");
    uint256 INITIAL_AMOUNT = 10 ether;
    uint256 AMOUNT_COLLATERAL = 2 ether;

    function setUp() public {
        deployer = new DeployDSC();
        (dsc, engine, config) = deployer.run();

        (wethPriceFeed, wbtcPriceFeed, weth, wbtc, deployerKey) = config.activeNetworkConfig();
        ERC20Mock(weth).mint(user, INITIAL_AMOUNT);
    }

    function testGetUsdValue() public view {
        uint256 ethAmount = 1 ether;
        uint256 expectedPrice = 2000e18;
        uint256 actualPrice = engine.getUsdValue(weth, ethAmount);
        console.log(expectedPrice);
        console.log(actualPrice);
        assertEq(expectedPrice, actualPrice);
    }

    function testGetAmountFromUsd() public view {
        uint256 usdAmountInWei = 2000e18;
        uint256 expectedPriceInEth = 1 ether;
        uint256 actualPrice = engine.getTokenAmountFromUsd(weth, usdAmountInWei);
        assertEq(expectedPriceInEth, actualPrice);
    }

    /////////////////////////
    //  Deposit Collateral///
    /////////////////////////

    modifier depositedCollateral() {
        vm.startPrank(user);
        ERC20Mock(weth).approve(address(engine), AMOUNT_COLLATERAL);
        engine.depositCollateral(weth, AMOUNT_COLLATERAL);
        vm.stopPrank();
        _;
    }

    function testDepositRevertsIfCollateralZero() public {
        vm.startPrank(user);
        ERC20Mock(weth).approve(address(engine), INITIAL_AMOUNT);
        vm.expectRevert(DSCEngine.DSCEngine__AmountMustBeMoreThanZero.selector);
        engine.depositCollateral(weth, 0);
        vm.stopPrank();
    }

    address[] tokenAddresses;
    address[] priceFeedAddresses;

    function testRevertsIfTokenLengthDoesNotMatchPriceFeedLength() public {
        tokenAddresses.push(weth);
        priceFeedAddresses.push(wethPriceFeed);
        priceFeedAddresses.push(wbtcPriceFeed);

        vm.expectRevert(DSCEngine.DSCEngine__TokenAddressesArrayLengthMustBeEqualToPriceFeedArrayLength.selector);
        new DSCEngine(tokenAddresses, priceFeedAddresses, address(dsc));
    }

    function testDepositCollateralRevertsWithUnapprovedCollateral() public {
        ERC20Mock bilToken = new ERC20Mock();
        bilToken.mint(user, 100e18);
        vm.prank(user);
        vm.expectRevert(DSCEngine.DSCEngine__TokenNotAllowed.selector);
        engine.depositCollateral(address(bilToken), 2e18);
    }

    function testCanDepositCollateralAndGetAccountInfo() public depositedCollateral {
        (uint256 totalDscMinted, uint256 collateralValueInUsd) = engine.getAccountInformation(user);
        console.log(collateralValueInUsd);

        uint256 expectedDepositAmount = engine.getTokenAmountFromUsd(weth, collateralValueInUsd);

        assertEq(totalDscMinted, 0);
        assertEq(AMOUNT_COLLATERAL, expectedDepositAmount);
        console.log(AMOUNT_COLLATERAL);
        console.log(expectedDepositAmount);

        //2000,000,000,000,000,000
        //4000,000,000,000,000,000,000
    }
}
