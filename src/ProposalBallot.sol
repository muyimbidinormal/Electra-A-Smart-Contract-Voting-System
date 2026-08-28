//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "../openzeppelin-contracts/contracts/utils/cryptography/MerkleProof.sol";
import "./Elections.sol";
import "../openzeppelin-contracts/contracts/access/Ownable.sol";

contract ProposalBallot is Elections, Ownable {
    uint96 public s_protocolFee = 0.001 ether;
    uint96 private s_contractBalance;
    uint96 private s_contractFundsLimit = 50 ether;
    uint32 private s_numElections;
    uint16 private s_maximumNumPolls = 10;

    bool private s_frozen = false;
    ///contract is currently inactive.
    error ContractInactive();

    event ProposalElectionCreated(uint256 indexed _electionId, address _chairPerson);
    event PollWinningProposalDeclared(
        uint256 indexed _electionId, uint256 indexed _pollId, string _name, uint256 _winningVoteCount
    );
    event VotedForProposal(
        uint256 indexed _electionId, uint256 indexed _pollId, uint256 indexed _proposalId, address _voter
    );
    event PollCreated(uint256 _pollId);
    event ClaimedPollVotingRight(address _voter, uint256 indexed _electionId, uint256 indexed _pollId);
    event DelegatedPollVotingRights(address _from, address _to, uint256 _electionId, uint256 indexed _pollId);
    event ProtocolFeeUpdated(uint256 _newProtocolFee);
    event ContractLimitUpdated(uint256 _newLimit);
    event ContractLimitExceeded();
    event RunOffProposalElectionCreated(uint256 indexed _electionId, uint256 indexed _pollId, address _chairPerson);
    event MaximumNumOfPollsUpdated(uint256 _newNum);
    event ProposalsAdded(uint256 indexed _electionId, uint256 _pollId);

    constructor() Ownable(msg.sender) {}

    function createProposalElection(bytes32 _merkleRoot) external payable returns (uint256 _electionId) {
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
        emit ProposalElectionCreated(E.electionId, msg.sender);
        return E.electionId;
    }

    function createFreeTrialProposalPoll(
        bytes32 _merkleRoot,
        uint256 _prepTime,
        uint256 _votingDuration,
        string[3] memory _proposalNames,
        string memory _metadataURI
    ) external returns (uint256 electionId, uint256 pollId) {
        require(
            _merkleRoot.length > 0 && _merkleRoot != bytes32(0) && _prepTime > 0 && _votingDuration > 0,
            FieldsRequired()
        );
        require(_proposalNames.length > 0, EmptyArray());
        require(bytes(_metadataURI).length > 0, EmptyMetadataURI());
        require(!s_createdFreeTrialPollElections[msg.sender], AlreadyCreatedFreeTrial());
        s_createdFreeTrialPollElections[msg.sender] = true;
        s_numElections++;
        Election storage E = s_elections.push();
        E.electionId = _toUint32(s_elections.length - 1);
        E.merkleRoot = _merkleRoot;
        E.chairPerson = msg.sender;
        E.electionExists = true;
        E.metadataURI = _metadataURI;
        E.numPolls++;
        Poll storage P = E.polls[E.numPolls];
        P.pollId = E.numPolls;
        P.pollExists = true;
        P.votingStart = _toUint64(block.timestamp + _prepTime);
        P.votingEnd = _toUint64(uint256(P.votingStart) + _votingDuration);
        uint256 length = _proposalNames.length;
        for (uint256 i; i < length;) {
            P.proposals.push(Proposal({name: _proposalNames[i], proposalId: _toUint32(i), voteCount: 0}));
            unchecked {
                ++i;
            }
        }
        emit ProposalElectionCreated(E.electionId, msg.sender);
        return (E.electionId, P.pollId);
    }

    function _addVotingTime(uint256 _preptime, uint256 _votingDuration, uint256 _electionId, uint256 _pollId) internal {
        Election storage E = s_elections[_electionId];
        Poll storage P = E.polls[_pollId];
        P.votingStart = _toUint64(block.timestamp + _preptime);
        P.votingEnd = _toUint64(uint256(P.votingStart) + _votingDuration);
    }

    function createPoll(uint256 _electionId, uint256 _prepTime, uint256 _votingDuration, string memory _metadataURI)
        public
        onlyChairperson(getElectionChairperson(_electionId))
        returns (uint256 pollId)
    {
        require(_electionId >= 0 && _votingDuration > 0 && _prepTime > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        require(bytes(_metadataURI).length > 0, EmptyMetadataURI());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        E.numPolls++;
        E.metadataURI = _metadataURI;
        require(E.numPolls <= 10, NotAccepted());
        Poll storage P = E.polls[E.numPolls];
        P.pollId = E.numPolls;
        P.pollExists = true;
        _addVotingTime(_prepTime, _votingDuration, _electionId, P.pollId);
        emit PollCreated(P.pollId);
        return P.pollId;
    }

    function addProposals(uint256 _electionId, uint256 _pollId, string[] memory _proposalNames)
        public
        onlyChairperson(getElectionChairperson(_electionId))
    {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        require(_proposalNames.length > 0, EmptyArray());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(block.timestamp < P.votingStart, VotingAlreadyStarted());
        require(_proposalNames.length > 0, EmptyArray());
        uint256 length = _proposalNames.length;
        for (uint256 i; i < length;) {
            P.proposals
                .push(Proposal({name: _proposalNames[i], proposalId: _toUint32(P.proposals.length), voteCount: 0}));
            unchecked {
                ++i;
            }
        }
        emit ProposalsAdded(_electionId, _pollId);
    }

    function claimPollRightToVote(
        string memory _voterID,
        bytes32[] calldata proof,
        uint256 _electionId,
        uint256 _pollId
    ) public onlyBefore(getPollVotingEnd(_electionId, _pollId)) {
        require(bytes(_voterID).length > 0 && proof.length > 0 && _electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(P.proposals.length > 0, EmptyArray());
        require(!E.hasVotedPoll[msg.sender][_pollId], AlreadyVoted());
        bytes32 leaf = keccak256(abi.encodePacked(_voterID, msg.sender));
        if (E.claimedLeafPoll[_pollId][leaf]) revert LeafAlreadyClaimed();
        require(MerkleProof.verify(proof, E.merkleRoot, leaf), InvalidProof());
        E.claimedLeafPoll[_pollId][leaf] = true;
        if (E.voters[_pollId][msg.sender].pollToWeight[_pollId] != 0) revert NotAllowed();
        E.voters[_pollId][msg.sender].pollToWeight[_pollId] = 1;
        emit ClaimedPollVotingRight(msg.sender, _electionId, _pollId);
    }

    function delegatePoll(uint256 _electionId, uint256 _pollId, address _to)
        public
        onlyBeforeStart(getPollVotingStart(_electionId, _pollId))
    {
        require(_to != address(0) && _electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        require(E.polls[_pollId].pollExists, InvalidPollId());
        Voter storage sender = E.voters[_pollId][msg.sender];
        if (sender.pollToWeight[_pollId] == 0) revert NotAllowed();
        if (E.hasVotedPoll[msg.sender][_pollId]) revert AlreadyVoted();
        require(_to != msg.sender, SelfDelegationDisallowed());
        while (E.voters[_pollId][_to].pollToDelegate[_pollId] != address(0)) {
            _to = E.voters[_pollId][_to].pollToDelegate[_pollId];
            require(_to != msg.sender, FoundLoopInDelegation());
        }
        Voter storage _delegate = E.voters[_pollId][_to];
        if (_delegate.pollToWeight[_pollId] < 1) revert NotAllowed();
        uint256 weight = sender.pollToWeight[_pollId];
        E.hasVotedPoll[msg.sender][_pollId] = true;
        sender.pollToWeight[_pollId] = 0;
        sender.pollToDelegate[_pollId] = _to;
        _delegate.pollToWeight[_pollId] += weight;
        emit DelegatedPollVotingRights(msg.sender, _to, _electionId, _pollId);
    }

    function votePoll(uint256 _electionId, uint256 _pollId, uint256 _proposalId)
        public
        onlyBefore(getPollVotingEnd(_electionId, _pollId))
    {
        require(_electionId >= 0 && _pollId >= 0 && _proposalId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(block.timestamp >= P.votingStart, TooEarly());
        require(P.proposals.length > 0, EmptyArray());
        require(_proposalId < P.proposals.length, InvalidProposalId());
        Voter storage sender = E.voters[_pollId][msg.sender];
        if (E.hasVotedPoll[msg.sender][_pollId]) revert AlreadyVoted();
        if (sender.pollToWeight[_pollId] == 0) revert NotAllowed();
        E.hasVotedPoll[msg.sender][_pollId] = true;
        uint256 weight = sender.pollToWeight[_pollId];
        sender.pollToWeight[_pollId] = 0;
        P.proposals[_proposalId].voteCount += _toUint32(weight);
        P.numVoters++;
        emit VotedForProposal(_electionId, _pollId, _proposalId, msg.sender);
    }

    function getCurrentLeadingProposal(uint256 _electionId, uint256 _pollId)
        public
        view
        onlyBefore(getPollVotingEnd(_electionId, _pollId))
        returns (string memory winningProposal, uint256 winningVoteCount)
    {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(block.timestamp > P.votingStart, TooEarly());
        require(P.proposals.length > 0, EmptyArray());
        uint256 tiedProposals = 0;
        uint32 _winningVoteCount = 0;
        uint256 length = P.proposals.length;
        for (uint256 i; i < length;) {
            if (P.proposals[i].voteCount > _winningVoteCount) {
                _winningVoteCount = P.proposals[i].voteCount;
                winningVoteCount = P.proposals[i].voteCount;
                winningProposal = P.proposals[i].name;
            } else if (P.proposals[i].voteCount == _winningVoteCount && _winningVoteCount > 0) {
                tiedProposals++;
            }
            unchecked {
                ++i;
            }
        }

        if (_winningVoteCount == 0) revert NoVotesCast();
        if (tiedProposals > 0) {
            revert TieDetected();
        }
        return (winningProposal, winningVoteCount);
    }

    function endPollVoting(uint256 _electionId, uint256 _pollId) external {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(!P.votingEnded, EndVotingAlreadyCalled());
        if (block.timestamp <= P.votingEnd) revert TooEarly();
        P.votingEnded = true;
        uint32 _winningVoteCount = 0;
        uint256 length = P.proposals.length;
        for (uint256 i; i < length;) {
            if (P.proposals[i].voteCount > _winningVoteCount) {
                _winningVoteCount = P.proposals[i].voteCount;
                delete P.tiedProposals;
                P.tiedProposals.push(P.proposals[i].name);
            } else if (P.proposals[i].voteCount == _winningVoteCount && _winningVoteCount > 0) {
                _winningVoteCount = P.proposals[i].voteCount;
                P.tiedProposals.push(P.proposals[i].name);
            }
            unchecked {
                ++i;
            }
        }
        if (P.tiedProposals.length == 1) {
            P.winner = P.tiedProposals[0];
            P.winningVoteCount = _winningVoteCount;
        } else if (P.tiedProposals.length == 0) {
            revert NoVotesCast();
        } else {
            P.itsATie = true;
        }

        emit PollWinningProposalDeclared(_electionId, P.pollId, P.winner, P.winningVoteCount);
    }

    function createRunoffProposalElection(
        uint256 _electionId,
        uint256 _pollId,
        uint256 _preptime,
        uint256 _votingDuration
    ) external onlyChairperson(getElectionChairperson(_electionId)) returns (uint256 electionId, uint256 poll_Id) {
        require(_electionId >= 0 && _pollId > 0 && _preptime > 0 && _votingDuration > 0, FieldsRequired());

        Poll storage P = s_elections[_electionId].polls[_pollId];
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
        E.numPolls = (s_maximumNumPolls - 1);

        uint256 pollId = createPoll(E.electionId, _preptime, _votingDuration, E.metadataURI);
        addProposals(E.electionId, pollId, P.tiedProposals);

        emit RunOffProposalElectionCreated(E.electionId, pollId, msg.sender);
        return (E.electionId, pollId);
    }

    function _getValidatedTiedPoll(uint256 _electionId, uint256 _pollId) private view returns (Poll storage P) {
        if (_pollId == 0) revert FieldsRequired();
        if (_electionId >= s_elections.length) revert InvalidElectionId();

        Election storage E = s_elections[_electionId];
        if (!E.electionExists) revert NoElectionFound();

        P = E.polls[_pollId];

        if (!P.pollExists) revert InvalidPollId();
        if (block.timestamp <= P.votingEnd) revert TooEarly();
        if (!P.votingEnded) revert EndVotingNotCalled();
        if (P.proposals.length == 0) revert EmptyCandidateArray();
        if (P.tiedProposals.length <= 1) revert NoTieFound();
        if (P.numVoters == 0) revert NoVotesCast();
    }

    function getTiedProposalCount(uint256 _electionId, uint256 _pollId) external view returns (uint256 num) {
        require(_electionId >= 0 && _pollId > 0, FieldsRequired());
        num = _getValidatedTiedPoll(_electionId, _pollId).tiedProposals.length;
        return num;
    }

    function getTiedProposal(uint256 _electionId, uint256 _pollId, uint256 _index)
        external
        view
        returns (string memory)
    {
        require(_electionId >= 0 && _pollId > 0, FieldsRequired());
        require(_index >= 0, FieldsRequired());
        Poll storage P = _getValidatedTiedPoll(_electionId, _pollId);

        if (_index >= P.tiedProposals.length) revert InvalidCandidate();

        return P.tiedProposals[_index];
    }

    function extendPollTime(uint256 _electionId, uint256 _pollId, uint256 _newPrepDuration, uint256 _newVotingDuration)
        public
        onlyChairperson(getElectionChairperson(_electionId))
    {
        require(_electionId >= 0 && _pollId > 0 && _newPrepDuration > 0 && _newVotingDuration > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(P.numVoters == 0, OperationFailed());
        P.votingStart = _toUint64(block.timestamp + _newPrepDuration);
        P.votingEnd = _toUint64(uint256(P.votingStart) + _newVotingDuration);
    }

    function updateMaximumNumOfPolls(uint256 _newNum) public onlyOwner {
        require(_newNum > 0, FieldsRequired());
        s_maximumNumPolls = _toUint16(_newNum);
        emit MaximumNumOfPollsUpdated(_newNum);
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

    function getNumOfPolls(uint256 _electionId) public view returns (uint256 numPolls) {
        require(_electionId >= 0, FieldsRequired());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        return E.numPolls;
    }

    function getNumOfElections() public view returns (uint256 numPolls) {
        return s_numElections;
    }

    function getPollVotingEnd(uint256 _electionId, uint256 _pollId) public view returns (uint256 votingEnd) {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        return P.votingEnd;
    }

    function getPollVotingStart(uint256 _electionId, uint256 _pollId) public view returns (uint256 votingStart) {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        return P.votingStart;
    }

    function getProposalName(uint256 _electionId, uint256 _pollId, uint256 _proposalId)
        public
        view
        returns (string memory proposalName)
    {
        require(_electionId >= 0 && _pollId >= 0 && _proposalId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(_proposalId < P.proposals.length, InvalidProposalId());
        return P.proposals[_proposalId].name;
    }

    function getProposalVoteCount(uint256 _electionId, uint256 _pollId, uint256 _proposalId)
        public
        view
        returns (uint256 voteCount)
    {
        require(_electionId >= 0 && _pollId >= 0 && _proposalId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(_proposalId < P.proposals.length, InvalidProposalId());
        return P.proposals[_proposalId].voteCount;
    }

    function getProposals(uint256 _electionId, uint256 _pollId) public view returns (Proposal[] memory proposals) {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        return P.proposals;
    }

    function getNumProposals(uint256 _electionId, uint256 _pollId) public view returns (uint256 numProposals) {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        return P.proposals.length;
    }

    function getPollResult(uint256 _electionId, uint256 _pollId)
        external
        view
        returns (string memory winner, uint256 voteCount, bool tie)
    {
        require(_electionId >= 0 && _pollId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(block.timestamp > P.votingEnd, VotingHasNotEnded());
        require(P.votingEnded, VotingHasNotEnded());
        return (P.winner, P.winningVoteCount, P.itsATie);
    }

    function getElectionChairperson(uint256 _electionId) public view returns (address chairperson) {
        require(_electionId >= 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        return E.chairPerson;
    }

    function checkVoterPollDelegate(address _voter, uint256 _electionId, uint256 _pollId)
        public
        view
        returns (address delegate)
    {
        require(_voter != address(0) && _electionId >= 0 && _pollId > 0, FieldsRequired());
        require(_electionId < s_elections.length, InvalidElectionId());
        Election storage E = s_elections[_electionId];
        require(E.electionExists, NoElectionFound());
        Poll storage P = E.polls[_pollId];
        require(P.pollExists, InvalidPollId());
        require(E.voters[_pollId][_voter].pollToDelegate[_pollId] != address(0), NoDelegateFound());
        return E.voters[_pollId][_voter].pollToDelegate[_pollId];
    }

    receive() external payable {}
}
