//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;
import "../openzeppelin-contracts/contracts/utils/cryptography/MerkleProof.sol";
import "./Elections.sol";
import "../openzeppelin-contracts/contracts/access/Ownable.sol";

contract CandidateElections is Elections, Ownable {
    uint96 public s_protocolFee = 0.001 ether;
    uint96 private s_contractBalance;
    uint96 private s_contractFundsLimit = 50 ether;

    uint32 private s_numElections;
    uint16 public s_maximumNumPositions = 10;
    bool private s_frozen;
    ///contract is currently inactive.
    error ContractInactive();

    event WinnerCandidateDeclared(
        uint256 indexed _electionId, string _positionName, string _winner, uint256 _voteCount
    );
    event CandidateVoteCast(
        uint256 indexed _electionId, uint256 indexed _positionId, uint256 indexed _candidate_Id, address _voter
    );
    event CandidateElectionCreated(uint256 indexed _electionId, address _chairPerson);
    event PositionAdded(uint256 indexed _electionId, string _positionName);
    event ClaimedPositionVotingRight(address _voter);
    event DelegatedPositionVotingRights(address _from, address _to, uint256 indexed _positionId);
    event ProtocolFeeUpdated(uint256 _newProtocolFee);
    event ContractLimitUpdated(uint256 _newLimit);
    event ContractLimitExceeded();
    event MaximumNumPositionsUpdated(uint256 indexed _num);
    event RunOffElectionCreated(uint256 indexed _electionId, uint256 indexed _positionId, address _chairperson);

    constructor() Ownable(msg.sender) {}

    function createCandidateElection(bytes32 _merkleRoot, string memory _metadataURI)
        external
        payable
        returns (uint256 _electionId)
    {
        require(bytes(_metadataURI).length > 0, EmptyMetadataURI());
        require(_merkleRoot.length > 0 && _merkleRoot != bytes32(0), FieldsRequired());
        require(msg.value >= s_protocolFee, AmountNotEnough());
        s_contractBalance += _toUint96(msg.value);
        if (address(this).balance < s_contractBalance) {
            s_frozen = true;
        }
        require(!s_frozen, ContractInactive());
        if (s_contractBalance >= s_contractFundsLimit) {
            withdrawFees();
            emit ContractLimitExceeded();
        }
        s_numElections++;
        Election storage E = s_elections.push();
        E.electionId = _toUint32(s_elections.length - 1);
        E.merkleRoot = _merkleRoot;
        E.chairPerson = msg.sender;
        E.electionExists = true;
        E.metadataURI = _metadataURI;
        emit CandidateElectionCreated(E.electionId, msg.sender);
        return E.electionId;
    }

    function createCandidateElectionFreeTrial(
        bytes32 _merkleRoot,
        string memory _positionName,
        string[3] memory _candidateNames,
        uint256 _preptime,
        uint256 _votingDuration,
        string memory _metadataURI
    ) external returns (uint256 _electionId, uint256 _positionId) {
        require(
            _merkleRoot.length > 0 && _merkleRoot != bytes32(0) && bytes(_positionName).length > 0
                && _candidateNames.length > 0 && _preptime > 0 && _votingDuration > 0 && bytes(_metadataURI).length > 0,
            FieldsRequired()
        );
        require(!s_createdFreeTrialCandidateElections[msg.sender], AlreadyCreatedFreeTrial());
        s_createdFreeTrialCandidateElections[msg.sender] = true;
        s_numElections++;
        Election storage E = s_elections.push();
        E.electionId = _toUint32(s_elections.length - 1);
        E.merkleRoot = _merkleRoot;
        E.chairPerson = msg.sender;
        E.electionExists = true;
        E.metadataURI = _metadataURI;
        E.numPositions++;
        Position storage P = E.electionToPosition[E.numPositions];
        P.name = _positionName;
        P.positionId = E.numPositions;
        P.positionExists = true;
        P.votingStart = _toUint64(block.timestamp + _preptime);
        P.votingEnd = _toUint64(uint256(P.votingStart) + _votingDuration);
        uint256 candidatesCount = _candidateNames.length;
        for (uint256 i = 0; i < candidatesCount; i++) {
            P.candidates.push(Candidate({id: _toUint32(P.candidates.length), name: _candidateNames[i], voteCount: 0}));
        }
        P.addedcandidates = true;
        emit CandidateElectionCreated(E.electionId, msg.sender);
        emit PositionAdded(E.electionId, _positionName);
        return (E.electionId, P.positionId);
    }

    function addPosition(uint256 _electionId, string memory _positionName, uint256 _preptime, uint256 _votingDuration)
        public
        onlyChairperson(getElectionChairperson(_electionId))
        returns (uint256 _positionId)
    {
        require(_electionId >= 0 && bytes(_positionName).length > 0, FieldsRequired());
        require(_preptime > 0 && _votingDuration > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        E.numPositions++;
        require(E.numPositions <= s_maximumNumPositions, NotAccepted());
        Position storage P = E.electionToPosition[E.numPositions];
        P.name = _positionName;
        P.positionId = E.numPositions;
        P.positionExists = true;
        P.votingStart = _toUint64(block.timestamp + _preptime);
        P.votingEnd = _toUint64(uint256(P.votingStart) + _votingDuration);
        emit PositionAdded(_electionId, _positionName);
        return P.positionId;
    }

    function addCandidates(uint256 _electionId, uint256 _positionId, string[] memory _candidateNames)
        public
        onlyChairperson(getElectionChairperson(_electionId))
        returns (bool candidatesAdded)
    {
        require(_electionId >= 0 && _positionId > 0 && _candidateNames.length > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(block.timestamp < P.votingStart, VotingAlreadyStarted());
        uint256 candidatesCount = _candidateNames.length;
        for (uint256 i = 0; i < candidatesCount; i++) {
            P.candidates.push(Candidate({id: _toUint32(P.candidates.length), name: _candidateNames[i], voteCount: 0}));
        }
        P.addedcandidates = true;
        return P.addedcandidates;
    }

    function claimPositionRightToVote(
        string memory _voterID,
        bytes32[] calldata proof,
        uint256 _electionId,
        uint256 _positionId
    ) public onlyBefore(getPositionVotingEnd(_electionId, _positionId)) {
        require(bytes(_voterID).length > 0 && proof.length > 0 && _electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(P.candidates.length > 0, EmptyCandidateArray());
        require(!P.votingEnded, VotingHasEnded());
        require(!E.hasVoted[msg.sender][_positionId], AlreadyVoted());
        bytes32 leaf = keccak256(abi.encodePacked(_voterID, msg.sender));
        if (E.claimedLeaf[_positionId][leaf]) revert LeafAlreadyClaimed();
        require(MerkleProof.verify(proof, E.merkleRoot, leaf), InvalidProof());
        E.claimedLeaf[_positionId][leaf] = true;
        if (E.voters[_positionId][msg.sender].positionToWeight[_positionId] != 0) revert NotAllowed();
        E.voters[_positionId][msg.sender].positionToWeight[_positionId] = 1;
        emit ClaimedPositionVotingRight(msg.sender);
    }

    function delegate(uint256 _electionId, uint256 _positionId, address to)
        public
        onlyBeforeStart(getPositionVotingStart(_electionId, _positionId))
    {
        require(to != address(0) && _electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        Voter storage sender = E.voters[_positionId][msg.sender];
        if (sender.positionToWeight[_positionId] == 0) revert NotAllowed();
        if (E.hasVoted[msg.sender][_positionId]) revert AlreadyVoted();
        require(to != msg.sender, SelfDelegationDisallowed());
        while (E.voters[_positionId][to].positionToDelegate[_positionId] != address(0)) {
            to = E.voters[_positionId][to].positionToDelegate[_positionId];
            require(to != msg.sender, FoundLoopInDelegation());
        }
        Voter storage _delegate = E.voters[_positionId][to];
        if (_delegate.positionToWeight[_positionId] < 1) revert NotAllowed();
        uint256 weight = sender.positionToWeight[_positionId];
        E.hasVoted[msg.sender][_positionId] = true;
        sender.positionToWeight[_positionId] = 0;
        sender.positionToDelegate[_positionId] = to;
        _delegate.positionToWeight[_positionId] += weight;
        emit DelegatedPositionVotingRights(msg.sender, to, _positionId);
    }

    function vote(uint256 _electionId, uint256 _positionId, uint256 _candidateId)
        public
        onlyBefore(getPositionVotingEnd(_electionId, _positionId))
    {
        require(_electionId >= 0 && _positionId > 0 && _candidateId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(block.timestamp >= P.votingStart, TooEarly());
        require(P.candidates.length > 0, EmptyCandidateArray());
        require(_candidateId < P.candidates.length, InvalidCandidate());
        Voter storage sender = E.voters[_positionId][msg.sender];
        if (E.hasVoted[msg.sender][_positionId]) revert AlreadyVoted();
        if (sender.positionToWeight[_positionId] == 0) revert NotAllowed();
        E.hasVoted[msg.sender][_positionId] = true;
        uint256 weight = sender.positionToWeight[_positionId];
        sender.positionToWeight[_positionId] = 0;
        P.candidates[_candidateId].voteCount += _toUint32(weight);
        P.numVoters++;
        emit CandidateVoteCast(_electionId, _positionId, _candidateId, msg.sender);
    }

    function getCurrentLeader(uint256 _electionId, uint256 _positionId)
        public
        view
        onlyBefore(getPositionVotingEnd(_electionId, _positionId))
        returns (string memory _winnerName, uint256 _voteCount)
    {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(block.timestamp > P.votingStart, TooEarly());
        require(P.candidates.length > 0, EmptyCandidateArray());
        uint256 tied = 0;
        uint32 winningVoteCount = 0;
        uint256 length = P.candidates.length;
        for (uint256 i; i < length;) {
            if (P.candidates[i].voteCount > winningVoteCount) {
                winningVoteCount = P.candidates[i].voteCount;
                _winnerName = P.candidates[i].name;
                _voteCount = P.candidates[i].voteCount;
            } else if (P.candidates[i].voteCount == winningVoteCount && winningVoteCount > 0) {
                tied++;
            }
            unchecked {
                ++i;
            }
        }

        if (winningVoteCount == 0) revert NoVotesCast();
        if (tied > 0) {
            revert TieDetected();
        }
        return (_winnerName, _voteCount);
    }

    function endVoting(uint256 _electionId, uint256 _positionId) external {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(!P.votingEnded, EndVotingAlreadyCalled());
        if (block.timestamp <= P.votingEnd) revert TooEarly();
        P.votingEnded = true;
        uint32 winningVoteCount = 0;
        uint256 length = P.candidates.length;
        for (uint256 i; i < length;) {
            if (P.candidates[i].voteCount > winningVoteCount) {
                winningVoteCount = P.candidates[i].voteCount;
                delete P.tiedCandidates;
                P.tiedCandidates.push(P.candidates[i].name);
            } else if (P.candidates[i].voteCount == winningVoteCount && winningVoteCount > 0) {
                P.tiedCandidates.push(P.candidates[i].name);
            }
            unchecked {
                ++i;
            }
        }
        if (P.tiedCandidates.length == 1) {
            P.winner = P.tiedCandidates[0];
            P.winningVoteCount = winningVoteCount;
        } else if (P.tiedCandidates.length == 0) {
            revert NoVotesCast();
        } else {
            P.itsATie = true;
        }

        emit WinnerCandidateDeclared(_electionId, P.name, P.winner, P.winningVoteCount);
    }

    function createRunoffElection(uint256 _electionId, uint256 _positionId, uint256 _preptime, uint256 _votingDuration)
        external
        onlyChairperson(getElectionChairperson(_electionId))
        returns (uint256 electionId, uint256 position_Id)
    {
        require(_electionId >= 0 && _positionId > 0 && _preptime > 0 && _votingDuration > 0, FieldsRequired());

        Position storage P = s_elections[_electionId].electionToPosition[_positionId];
        require(P.votingEnded, VotingHasNotEnded());
        require(P.itsATie, NoTieFound());

        Election storage R = s_elections[_electionId];
        s_numElections++;
        Election storage E = s_elections.push();
        E.electionId = _toUint32(s_elections.length - 1);
        E.merkleRoot = R.merkleRoot;
        E.chairPerson = msg.sender;
        E.electionExists = true;
        E.metadataURI = R.metadataURI;
        E.numPositions = (s_maximumNumPositions - 1);

        uint256 positionId = addPosition(E.electionId, P.name, _preptime, _votingDuration);
        addCandidates(E.electionId, positionId, P.tiedCandidates);

        emit RunOffElectionCreated(E.electionId, positionId, msg.sender);
        return (E.electionId, positionId);
    }

    function _getValidatedTiedPosition(uint256 _electionId, uint256 _positionId)
        private
        view
        returns (Position storage P)
    {
        if (_positionId == 0) revert FieldsRequired();
        if (_electionId >= s_elections.length) revert InvalidElectionId();

        Election storage E = s_elections[_electionId];
        if (!E.electionExists) revert NoElectionFound();

        P = E.electionToPosition[_positionId];

        if (!P.positionExists) revert InvalidPositionId();
        if (block.timestamp <= P.votingEnd) revert TooEarly();
        if (P.candidates.length == 0) revert EmptyCandidateArray();
        if (P.tiedCandidates.length <= 1) revert NoTieFound();
        if (P.numVoters == 0) revert NoVotesCast();
    }

    function getTiedCandidateCount(uint256 _electionId, uint256 _positionId) external view returns (uint256) {
        return _getValidatedTiedPosition(_electionId, _positionId).tiedCandidates.length;
    }

    function getTiedCandidate(uint256 _electionId, uint256 _positionId, uint256 _index)
        external
        view
        returns (string memory)
    {
        Position storage P = _getValidatedTiedPosition(_electionId, _positionId);

        if (_index >= P.tiedCandidates.length) revert InvalidCandidate();

        return P.tiedCandidates[_index];
    }

    function extendCandidateElectionTime(
        uint256 _electionId,
        uint256 _positionId,
        uint256 _newPrepDuration,
        uint256 _newVotingDuration
    ) public onlyChairperson(getElectionChairperson(_electionId)) {
        require(_electionId >= 0 && _positionId > 0 && _newPrepDuration > 0 && _newVotingDuration > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.numVoters == 0, OperationFailed());
        P.votingStart = _toUint64(block.timestamp + _newPrepDuration);
        P.votingEnd = _toUint64(uint256(P.votingStart) + _newVotingDuration);
    }

    function updateProtocolFee(uint256 _newFee) external onlyOwner {
        require(_newFee > 0, FieldsRequired());
        s_protocolFee = _toUint96(_newFee);
        emit ProtocolFeeUpdated(s_protocolFee);
    }

    function updatecontractFundsLimit(uint256 _newLimit) external onlyOwner {
        require(_newLimit > 0, FieldsRequired());
        s_contractFundsLimit = _toUint96(_newLimit);
        emit ContractLimitUpdated(s_contractFundsLimit);
    }

    function updateMaximumNumPositions(uint256 _newLimit) external onlyOwner {
        require(_newLimit > 0, FieldsRequired());
        s_maximumNumPositions = _toUint16(_newLimit);
        emit MaximumNumPositionsUpdated(s_maximumNumPositions);
    }

    function checkContractBalance() public view onlyOwner returns (uint256 amount) {
        return s_contractBalance;
    }

    function withdrawProtocolFees() public onlyOwner {
        require(s_contractBalance > 0, ZeroFees());
        uint256 amount = s_contractBalance;
        s_contractBalance = 0;
        (bool success,) = payable(owner()).call{value: amount}("");
        require(success, paymentFailed());
    }

    function withdrawFees() internal {
        require(s_contractBalance > 0, ZeroFees());
        uint256 amount = s_contractBalance;
        s_contractBalance = 0;
        (bool success,) = payable(owner()).call{value: amount}("");
        require(success, paymentFailed());
    }

    function getNumOfElections() public view returns (uint256 _numElections) {
        return s_numElections;
    }

    function getPositionVotingEnd(uint256 _electionId, uint256 _positionId) public view returns (uint256 _votingEnd) {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        return P.votingEnd;
    }

    function getPositionVotingStart(uint256 _electionId, uint256 _positionId)
        public
        view
        returns (uint256 _votingStart)
    {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        return P.votingStart;
    }

    function getElectionChairperson(uint256 _electionId) public view returns (address _chairperson) {
        require(_electionId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        return E.chairPerson;
    }

    function getPositionName(uint256 _electionId, uint256 _positionId)
        public
        view
        returns (string memory _positionName)
    {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        return E.electionToPosition[_positionId].name;
    }

    function getNumPositions(uint256 _electionId) public view returns (uint256 _numPositions) {
        require(_electionId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        return s_elections[_electionId].numPositions;
    }

    function getCandidateName(uint256 _electionId, uint256 _positionId, uint256 _candidateId)
        public
        view
        returns (string memory _name)
    {
        require(_electionId >= 0 && _positionId > 0 && _candidateId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(P.candidates.length > 0, EmptyCandidateArray());
        require(_candidateId < P.candidates.length, InvalidCandidate());
        return P.candidates[_candidateId].name;
    }

    function getCandidateVoteCount(uint256 _electionId, uint256 _positionId, uint256 _candidateId)
        public
        view
        returns (uint256 _voteCount)
    {
        require(_candidateId >= 0 && _electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(P.candidates.length > 0, EmptyCandidateArray());
        require(_candidateId < P.candidates.length, InvalidCandidate());
        return P.candidates[_candidateId].voteCount;
    }

    function getElectionResult(uint256 _electionId, uint256 _positionId)
        external
        view
        returns (string memory _winner, uint256 _voteCount, bool _tie)
    {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(block.timestamp > P.votingEnd, VotingHasNotEnded());
        require(P.votingEnded, VotingHasNotEnded());
        return (P.winner, P.winningVoteCount, P.itsATie);
    }

    function getCandidateCount(uint256 _electionId, uint256 _positionId) external view returns (uint256 _num) {
        require(_electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(P.candidates.length > 0, EmptyCandidateArray());
        return P.candidates.length;
    }

    function checkVoterPositionDelegate(address _voter, uint256 _electionId, uint256 _positionId)
        public
        view
        returns (address _delegate)
    {
        require(_voter != address(0) && _electionId >= 0 && _positionId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Position storage P = E.electionToPosition[_positionId];
        require(P.positionExists, InvalidPositionId());
        require(E.voters[_positionId][_voter].positionToDelegate[_positionId] != address(0), NoDelegateFound());
        return E.voters[_positionId][_voter].positionToDelegate[_positionId];
    }
    receive() external payable {}
}

