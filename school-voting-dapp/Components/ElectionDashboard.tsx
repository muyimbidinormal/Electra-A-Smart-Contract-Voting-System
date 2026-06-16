"use client";

import { useState } from "react";
import {
  useAccount,
  useReadContract,
  useWriteContract,
  useWaitForTransactionReceipt,
} from "wagmi";
import { votingAbi, votingContractAddress } from "@/src/contract";

const POST_ID = 0n;

export default function ElectionDashboard() {
  const { address, isConnected } = useAccount();

  const [postNameInput, setPostNameInput] = useState("Guild President");
  const [studentId, setStudentId] = useState("");
  const [proof, setProof] = useState("");
  const [delegateTo, setDelegateTo] = useState("");

  const { data: postName, refetch: refetchPost } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getPostName",
    args: [POST_ID],
    chainId: 31337,
  });

  const { data: candidates, refetch: refetchCandidates } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getCandidates",
    args: [POST_ID],
    chainId: 31337,
  });

  const { data: hasVoted } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "hasVoted",
    args: address ? [address, POST_ID] : undefined,
    chainId: 31337,
    query: {
      enabled: Boolean(address),
    },
  });

  const { data: result } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getElectionResult",
    args: [POST_ID],
    chainId: 31337,
    query: {
      retry: false,
    },
  });

  const { data: hash, isPending, writeContract } = useWriteContract();

  const { isLoading: isConfirming } = useWaitForTransactionReceipt({
    hash,
  });

  function refreshData() {
    refetchPost();
    refetchCandidates();
  }

  function createPost() {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "createPost",
      args: [
        postNameInput,
        [
          [0n, "Amina Kato", 0n],
          [1n, "Brian Okello", 0n],
          [2n, "Claire Namutebi", 0n],
        ],
      ],
      chainId: 31337,
    });
  }

  function claimRightToVote() {
    const proofArray = proof
      .split(",")
      .map((item) => item.trim())
      .filter(Boolean) as `0x${string}`[];

    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "claimRightToVote",
      args: [studentId, proofArray, POST_ID],
      chainId: 31337,
    });
  }

  function delegateVote() {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "delegate",
      args: [POST_ID, delegateTo as `0x${string}`],
      chainId: 31337,
    });
  }

  function vote(candidateId: bigint) {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "vote",
      args: [POST_ID, candidateId],
      chainId: 31337,
    });
  }

  function endVoting() {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "endVoting",
      args: [POST_ID],
      chainId: 31337,
    });
  }

  const busy = isPending || isConfirming;

  return (
    <div className="space-y-6">
      <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
        <p className="text-sm text-blue-300">Current election</p>
        <h3 className="mt-1 text-2xl font-bold text-white">
          {postName ?? "No post found yet"}
        </h3>

        <p className="mt-2 text-sm text-slate-400">
          Connected wallet: {isConnected ? address : "Not connected"}
        </p>

        <p className="mt-1 text-sm text-slate-400">
          Voting status: {hasVoted ? "Already voted" : "Not voted yet"}
        </p>

        <button
          onClick={refreshData}
          className="mt-4 rounded-xl border border-slate-700 px-4 py-2 text-sm font-semibold text-slate-200 hover:bg-slate-900"
        >
          Refresh data
        </button>
      </div>

      <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
        <h4 className="font-bold text-white">Chairperson Panel</h4>

        <input
          value={postNameInput}
          onChange={(e) => setPostNameInput(e.target.value)}
          className="mt-4 w-full rounded-xl border border-slate-700 bg-slate-900 px-4 py-3 text-white outline-none"
          placeholder="Post name"
        />

        <button
          onClick={createPost}
          disabled={busy}
          className="mt-4 w-full rounded-xl bg-blue-500 px-4 py-3 font-semibold text-white hover:bg-blue-400 disabled:bg-slate-700"
        >
          Create Default Post
        </button>

        <button
          onClick={endVoting}
          disabled={busy}
          className="mt-3 w-full rounded-xl bg-red-500 px-4 py-3 font-semibold text-white hover:bg-red-400 disabled:bg-slate-700"
        >
          End Voting
        </button>
      </div>

      <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
        <h4 className="font-bold text-white">Claim Voting Right</h4>

        <input
          value={studentId}
          onChange={(e) => setStudentId(e.target.value)}
          className="mt-4 w-full rounded-xl border border-slate-700 bg-slate-900 px-4 py-3 text-white outline-none"
          placeholder="Student ID"
        />

        <textarea
          value={proof}
          onChange={(e) => setProof(e.target.value)}
          className="mt-3 w-full rounded-xl border border-slate-700 bg-slate-900 px-4 py-3 text-white outline-none"
          placeholder="Merkle proof, comma separated"
        />

        <button
          onClick={claimRightToVote}
          disabled={busy || !isConnected}
          className="mt-4 w-full rounded-xl bg-green-500 px-4 py-3 font-semibold text-white hover:bg-green-400 disabled:bg-slate-700"
        >
          Claim Right To Vote
        </button>
      </div>

      <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
        <h4 className="font-bold text-white">Delegate Vote</h4>

        <input
          value={delegateTo}
          onChange={(e) => setDelegateTo(e.target.value)}
          className="mt-4 w-full rounded-xl border border-slate-700 bg-slate-900 px-4 py-3 text-white outline-none"
          placeholder="Delegate address"
        />

        <button
          onClick={delegateVote}
          disabled={busy || !isConnected}
          className="mt-4 w-full rounded-xl bg-purple-500 px-4 py-3 font-semibold text-white hover:bg-purple-400 disabled:bg-slate-700"
        >
          Delegate Vote
        </button>
      </div>

      <div className="space-y-4">
        {candidates?.map((candidate) => (
          <div
            key={candidate.id.toString()}
            className="rounded-2xl border border-slate-800 bg-slate-950 p-5"
          >
            <div className="flex items-start justify-between">
              <div>
                <h4 className="text-lg font-bold text-white">
                  {candidate.name}
                </h4>
                <p className="text-sm text-slate-400">
                  Candidate ID: {candidate.id.toString()}
                </p>
              </div>

              <div className="rounded-xl bg-slate-900 px-3 py-2 text-right">
                <p className="text-lg font-bold text-white">
                  {candidate.votecount.toString()}
                </p>
                <p className="text-xs text-slate-400">votes</p>
              </div>
            </div>

            <button
              onClick={() => vote(candidate.id)}
              disabled={busy || !isConnected || Boolean(hasVoted)}
              className="mt-4 w-full rounded-xl bg-blue-500 px-4 py-3 font-semibold text-white hover:bg-blue-400 disabled:bg-slate-700"
            >
              Vote for {candidate.name}
            </button>
          </div>
        ))}
      </div>

      {result && (
        <div className="rounded-2xl border border-yellow-500/30 bg-yellow-500/10 p-5 text-yellow-200">
          <h4 className="font-bold">Election Result</h4>
          <p className="mt-2">Winner: {result[0]}</p>
          <p>Votes: {result[1].toString()}</p>
          <p>Tie: {result[2] ? "Yes" : "No"}</p>
        </div>
      )}
    </div>
  );
}