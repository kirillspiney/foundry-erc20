// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {DeployOurToken} from "../script/DeployOurToken.s.sol";
import {OurToken} from "../src/OurToken.sol";

contract OurTokenTest is Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");
    address attacker = makeAddr("attacker");

    uint256 public constant STARTING_BALANCE = 100 ether;

    event Transfer(address indexed from, address indexed to, uint256 value);

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();

        vm.prank(msg.sender);
        ourToken.transfer(bob, STARTING_BALANCE);
    }

    function testBobBalance() public {
        assertEq(STARTING_BALANCE, ourToken.balanceOf(bob));
    }

    function testAllowancesWorks() public {
        uint256 initialAllowance = 1000;

        // Bob approves Alice to spend tokens of her behalf
        vm.prank(bob);
        ourToken.approve(alice, initialAllowance);

        uint256 transferAmount = 500;

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, transferAmount);

        assertEq(ourToken.balanceOf(alice), transferAmount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - transferAmount);
    }

    // ------------------------------------------------------------
    // Allowance Tests
    // ------------------------------------------------------------

    function testCannotTransferMoreThanAllowance() public {
        vm.prank(bob);
        ourToken.approve(alice, 100);

        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(bob, alice, 200);
    }

    function testResetAllowanceUsingApprove() public {
        vm.prank(bob);
        ourToken.approve(alice, 1000);
        assertEq(ourToken.allowance(bob, alice), 1000);

        // Bob decides to reduce allowance to 200
        vm.prank(bob);
        ourToken.approve(alice, 200);
        assertEq(ourToken.allowance(bob, alice), 200);
    }

    function testIncreaseAllowanceUsingApprove() public {
        vm.prank(bob);
        ourToken.approve(alice, 300);

        // To "increase", explicitly approve a higher amount
        vm.prank(bob);
        ourToken.approve(alice, 700);

        assertEq(ourToken.allowance(bob, alice), 700);
    }

    // ------------------------------------------------------------
    // Transfer Tests
    // ------------------------------------------------------------

    function testTransferZeroTokens() public {
        vm.prank(bob);
        bool success = ourToken.transfer(alice, 0);
        assertTrue(success);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
        assertEq(ourToken.balanceOf(alice), 0);
    }

    function testTransferInsufficientBalanceReverts() public {
        vm.prank(attacker);
        vm.expectRevert();
        ourToken.transfer(bob, 1 ether);
    }

    function testTransferEmitsEvent() public {
        vm.prank(bob);
        vm.expectEmit(true, true, false, true); // from, to, value
        emit Transfer(bob, alice, 10 ether);
        ourToken.transfer(alice, 10 ether);
    }

    // ------------------------------------------------------------
    // Token State Tests
    // ------------------------------------------------------------

    function testTotalSupplyConstant() public {
        uint256 supply1 = ourToken.totalSupply();

        // Transfer tokens around
        vm.prank(bob);
        ourToken.transfer(alice, 1 ether);

        uint256 supply2 = ourToken.totalSupply();
        assertEq(supply1, supply2, "Total supply should never change");
    }

    function testNoMintingFunction() public {
        // Ensure attacker cannot mint
        bool success;
        (success, ) = address(ourToken).call(
            abi.encodeWithSignature("_mint(address,uint256)", attacker, 1 ether)
        );
        assertFalse(success);
    }
}
