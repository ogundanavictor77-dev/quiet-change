// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {QuietChangea6b8} from "../QuietChangea6b8.sol";

contract QuietChangea6b8Test is Test, PaymentObserver {
    CallbackDollar private gd;
    QuietChangea6b8 private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new QuietChangea6b8(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        app.begin("Read", "pages", 0, 10);
        app.update(0, 10, "Done");
    }

    function testExploitUnauthorizedCall() public {
        expectRevert(guest, address(app), abi.encodeCall(app.update, (0, 99, "Mine")), "only the owner updates a story");
        try app.vouch(0, 0) { assertTrue(false, "nobody vouches for themselves"); } catch {}
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        guest.exec(address(app), abi.encodeCall(app.vouch, (0, 0)));
        assertEq(gd.callbacks(), 0, "a free tap moves no G$");
        assertTrue(!nestedBlocked, "nothing called back in");
        assertEq(gd.balanceOf(address(app)), 0, "the app holds no G$");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        nestedBlocked = true;
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
