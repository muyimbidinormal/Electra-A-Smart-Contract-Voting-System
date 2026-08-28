export const votingContractAddress =
  "0x8464135c8f25da09e49bc8782676a84730c318bc" as const;

export const votingAbi = [
  {
    type: "function",
    name: "createPost",
    stateMutability: "nonpayable",
    inputs: [
      { name: "_name", type: "string" },
      {
        name: "_candidates",
        type: "tuple[]",
        components: [
          { name: "id", type: "uint256" },
          { name: "name", type: "string" },
          { name: "votecount", type: "uint256" },
        ],
      },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "claimRightToVote",
    stateMutability: "nonpayable",
    inputs: [
      { name: "studentID", type: "string" },
      { name: "proof", type: "bytes32[]" },
      { name: "_postid", type: "uint256" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "delegate",
    stateMutability: "nonpayable",
    inputs: [
      { name: "_postid", type: "uint256" },
      { name: "to", type: "address" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "vote",
    stateMutability: "nonpayable",
    inputs: [
      { name: "_postid", type: "uint256" },
      { name: "candidateid", type: "uint256" },
    ],
    outputs: [],
  },
  {
    type: "function",
    name: "endVoting",
    stateMutability: "nonpayable",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [],
  },
  {
    type: "function",
    name: "getPostsCount",
    stateMutability: "view",
    inputs: [],
    outputs: [{ type: "uint256" }],
  },
  {
    type: "function",
    name: "getPostName",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [{ type: "string" }],
  },
  {
    type: "function",
    name: "getCandidates",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [
      {
        type: "tuple[]",
        components: [
          { name: "id", type: "uint256" },
          { name: "name", type: "string" },
          { name: "votecount", type: "uint256" },
        ],
      },
    ],
  },
  {
    type: "function",
    name: "getCandidateCount",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [{ type: "uint256" }],
  },
  {
    type: "function",
    name: "getCandidateVoteCount",
    stateMutability: "view",
    inputs: [
      { name: "_postid", type: "uint256" },
      { name: "candidateid", type: "uint256" },
    ],
    outputs: [{ type: "uint256" }],
  },
  {
    type: "function",
    name: "hasVoted",
    stateMutability: "view",
    inputs: [
      { name: "", type: "address" },
      { name: "", type: "uint256" },
    ],
    outputs: [{ type: "bool" }],
  },
  {
    type: "function",
    name: "students",
    stateMutability: "view",
    inputs: [
      { name: "", type: "uint256" },
      { name: "", type: "address" },
    ],
    outputs: [
      { name: "weight", type: "uint256" },
      { name: "delegate", type: "address" },
    ],
  },
  {
    type: "function",
    name: "getElectionResult",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [
      { name: "winner", type: "string" },
      { name: "voteCount", type: "uint256" },
      { name: "tie", type: "bool" },
    ],
  },
  {
    type: "function",
    name: "getWinningCandidateName",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [{ name: "_name", type: "string" }],
  },
  {
    type: "function",
    name: "getWinningCandidateVoteCount",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [{ name: "_winningVoteCount", type: "uint256" }],
  },
  {
    type: "function",
    name: "checkForTie",
    stateMutability: "view",
    inputs: [{ name: "_postid", type: "uint256" }],
    outputs: [{ name: "tie", type: "bool" }],
  },
  {
    type: "function",
    name: "Chair_Person",
    stateMutability: "view",
    inputs: [],
    outputs: [{ type: "address" }],
  },
  {
    type: "function",
    name: "VOTING_START",
    stateMutability: "view",
    inputs: [],
    outputs: [{ type: "uint256" }],
  },
  {
    type: "function",
    name: "Voting_End",
    stateMutability: "view",
    inputs: [],
    outputs: [{ type: "uint256" }],
  },
  {
    type: "function",
    name: "merkleRoot",
    stateMutability: "view",
    inputs: [],
    outputs: [{ type: "bytes32" }],
  },
  {
    type:"function",
    name:"getPostsCount",
    stateMutability:"view",
    inputs:[],
    outputs:[{type: "uint256" }],
  },
] as const;