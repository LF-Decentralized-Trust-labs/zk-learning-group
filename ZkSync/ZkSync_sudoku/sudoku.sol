// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract OnChainSudoku {
    // 81 digits packed into a fixed-size array (0 represents an empty cell)
    uint8[81] public initialBoard;
    address public winner;
    uint256 public prizePool;

    event PuzzleSolved(address indexed solver, uint256 reward);

    constructor(uint8[81] memory _board) payable {
        require(isValidInitialBoard(_board), "Invalid starting board");
        initialBoard = _board;
        prizePool = msg.value;
    }

    /**
     * @notice Submit a completed 9x9 Sudoku board to claim the prize.
     * @param solution A flat array of 81 numbers (1-9).
     */
    function submitSolution(uint8[81] calldata solution) external {
        require(winner == address(0), "Puzzle already solved");

        uint16[9] memory rows;
        uint16[9] memory cols;
        uint16[9] memory boxes;

        for (uint8 i = 0; i < 81; i++) {
            uint8 val = solution[i];
            
            // 1. Ensure numbers are strictly between 1 and 9
            require(val >= 1 && val <= 9, "Values must be 1-9");

            // 2. Ensure the player didn't alter the starting clues
            if (initialBoard[i] != 0) {
                require(val == initialBoard[i], "Cannot alter initial clues");
            }

            // 3. Calculate row, column, and 3x3 box indices
            uint8 r = i / 9;
            uint8 c = i % 9;
            uint8 b = (r / 3) * 3 + (c / 3);

            // 4. Create a bitmask for the number (e.g., 1 -> 0b10, 9 -> 0b1000000000)
            uint16 bit = uint16(1) << val;

            // 5. Check for duplicates using bitwise AND
            require((rows[r] & bit) == 0, "Duplicate in row");
            require((cols[c] & bit) == 0, "Duplicate in column");
            require((boxes[b] & bit) == 0, "Duplicate in 3x3 box");

            // 6. Record the number using bitwise OR
            rows[r] |= bit;
            cols[c] |= bit;
            boxes[b] |= bit;
        }

        winner = msg.sender;
        uint256 reward = prizePool;
        prizePool = 0;

        emit PuzzleSolved(msg.sender, reward);

        if (reward > 0) {
            (bool success, ) = payable(msg.sender).call{value: reward}("");
            require(success, "Transfer failed");
        }
    }

    // Basic sanity check on deployment to ensure clues are 0-9
    function isValidInitialBoard(uint8[81] memory _board) internal pure returns (bool) {
        for (uint8 i = 0; i < 81; i++) {
            if (_board[i] > 9) return false;
        }
        return true;
    }
}