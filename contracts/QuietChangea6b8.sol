// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract QuietChangea6b8 is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    struct Step { uint256 value; string note; uint256 at; uint256 vouches; }
    struct Story { uint256 id; address who; string goal; string unit; uint256 start; uint256 target; uint256 at; bool proven; bool vouched; Step[] steps; }
    struct Look { uint256 time; uint256 pages; uint256 stories; uint256 proven; uint256 vouches; Story[] list; }

    uint256 public proven;
    uint256 private count;
    mapping(uint256 => Story) private stories;
    mapping(address => uint256) public storiesBy;
    mapping(address => uint256) public vouchesBy;
    mapping(uint256 => mapping(uint256 => mapping(address => bool))) private vouched;

    function begin(string calldata goal, string calldata unit, uint256 start, uint256 target) external {
        if (start == target || start > 1e12 || target > 1e12 || storiesBy[_msgSender()] == 10) revert CheckTheDetails();
        _words(goal);
        _words(unit);
        Story storage story = stories[count];
        (story.id, story.who, story.goal, story.unit) = (count++, _msgSender(), goal, unit);
        (story.start, story.target, story.at) = (start, target, block.timestamp);
        ++storiesBy[_msgSender()];
    }

    function update(uint256 id, uint256 value, string calldata note) external {
        Story storage story = stories[id];
        if (story.who != _msgSender()) revert NotForThisWallet();
        if (story.proven || story.steps.length == 60 || value > 1e12) revert NotOpenRightNow();
        _words(note);
        story.steps.push(Step(value, note, block.timestamp, 0));
    }

    /// People vouch for the newest update, so a vouch always names the number they saw.
    function vouch(uint256 id, uint256 step) external {
        Story storage story = stories[id];
        if (story.steps.length == 0 || step != story.steps.length - 1 || story.who == _msgSender()) revert CheckTheDetails();
        if (vouched[id][step][_msgSender()]) revert AlreadyDone();
        vouched[id][step][_msgSender()] = true;
        ++vouchesBy[_msgSender()];
        Step storage last = story.steps[step];
        ++last.vouches;
        bool there = story.target > story.start ? last.value >= story.target : last.value <= story.target;
        if (there && last.vouches == 3 && !story.proven) {
            story.proven = true;
            ++proven;
        }
    }

    function look(address user, uint256 back) external view returns (Look memory v) {
        (uint256 top, uint256 size) = _page(count, back, 12);
        v = Look(block.timestamp, _pages(count, 12), count, proven, vouchesBy[user], new Story[](size));
        for (uint256 i; i < size; ++i) {
            v.list[i] = stories[top - 1 - i];
            uint256 steps = v.list[i].steps.length;
            v.list[i].vouched = steps != 0 && vouched[top - 1 - i][steps - 1][user];
        }
    }
}
