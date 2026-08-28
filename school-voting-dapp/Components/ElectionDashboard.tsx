"use client";

import { useState } from "react";
import {
  useAccount,
  useReadContract,
  useWriteContract,
  useWaitForTransactionReceipt,
} from "wagmi";
import { votingAbi, votingContractAddress } from "@/src/contract";

type Candidate = {
  id: bigint;
  name: string;
  votecount: bigint;
};

export default function ElectionDashboard() {
  const { address, isConnected } = useAccount();

  const [postNameInput, setPostNameInput] = useState("");
  const [candidateName, setCandidateName] = useState("");
  const [candidatesInput, setCandidatesInput] = useState<Candidate[]>([]);
  const [showAdminPanel, setShowAdminPanel] = useState(false);

  const { data: postsCount, refetch: refetchPostsCount } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getPostsCount",
    chainId: 31337,
  });

  const { data: chairperson } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "Chair_Person",
    chainId: 31337,
  });

  const isChairperson =
    address && chairperson
      ? address.toLowerCase() === String(chairperson).toLowerCase()
      : false;

  const { data: hash, isPending, writeContract } = useWriteContract();

  const { isLoading: isConfirming } = useWaitForTransactionReceipt({
    hash,
  });

  const busy = isPending || isConfirming;

  function addCandidate() {
    if (!candidateName.trim()) return;

    setCandidatesInput((prev) => [
      ...prev,
      {
        id: BigInt(prev.length),
        name: candidateName,
        votecount: 0n,
      },
    ]);

    setCandidateName("");
  }

 function createPost() {
  writeContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "createPost",
    args: [postNameInput, candidatesInput],
    chainId: 31337,
  });

  setPostNameInput("");
  setCandidateName("");
  setCandidatesInput([]);
}
  const postIds =
    postsCount && Number(postsCount) > 0
      ? Array.from({ length: Number(postsCount) }, (_, index) => BigInt(index))
      : [];

  return (
    <div className="space-y-6 >
      <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
        <p className="text-sm text-slate-400">
          Connected: {address ?? "Not connected"}
        </p>
        


        <p className="text-sm text-slate-400">
          Chairperson: {chairperson ? String(chairperson) : "Loading..."}
        </p>

        <p className="text-sm text-slate-400">
          Is chairperson: {isChairperson ? "Yes" : "No"}
        </p>

        <p className="mt-2 text-sm text-slate-400">
          Total posts: {postsCount ? postsCount.toString() : "Loading..."}
        </p>

        <button
          onClick={() => refetchPostsCount()}
          className="mt-4 rounded-xl border border-slate-700 px-4 py-2 text-sm font-semibold text-orange-200 hover:bg-slate-900"
        >
          Refresh Posts
        </button>
        
      </div>

      {isChairperson && (
        <div>
          <button
            onClick={() => setShowAdminPanel(!showAdminPanel)}
            className="rounded-xl bg-purple-600 px-6 py-3 font-semibold text-white hover:bg-purple-500"
          >
            {showAdminPanel ? "Hide Chairperson Panel" : "Show Chairperson Panel"}
          </button>

          {showAdminPanel && (
            <div className="mt-6 rounded-2xl border border-orange-500/30 bg-slate-950 p-5">
              <h4 className="font-bold text-white">Chairperson Panel</h4>

              <input
                value={postNameInput}
                onChange={(e) => setPostNameInput(e.target.value)}
                className="mt-4 w-full rounded-xl border border-slate-700 bg-slate-900 px-4 py-3 text-white outline-none"
                placeholder="Post name"
              />

              <input
                value={candidateName}
                onChange={(e) => setCandidateName(e.target.value)}
                className="mt-3 w-full rounded-xl border border-slate-700 bg-slate-900 px-4 py-3 text-white outline-none"
                placeholder="Candidate name"
              />

              <button
                onClick={addCandidate}
                disabled={busy}
                className="mt-4 w-full rounded-xl bg-green-500/50 px-4 py-3 font-semibold text-white hover:bg-cyan-400 disabled:bg-slate-700"
              >
                Add Candidate
              </button>
              <button
  onClick={() => setCandidatesInput([])}
  disabled={busy}
  className="mt-3 w-full rounded-xl border border-slate-700 px-4 py-3 font-semibold text-white hover:bg-slate-900 disabled:bg-slate-700"
>
  Clear Candidates
</button>

              {candidatesInput.length > 0 && (
                <div className="mt-4 rounded-xl bg-slate-900 p-4">
                  <p className="mb-2 text-sm font-semibold text-slate-300">
                    Candidates to add:
                  </p>

                  {candidatesInput.map((candidate) => (
                    <p key={candidate.id.toString()} className="text-sm text-slate-400">
                      {candidate.id.toString()}. {candidate.name}
                    </p>
                  ))}
                </div>
              )}

              <button
                onClick={createPost}
                disabled={busy || !postNameInput || candidatesInput.length === 0}
                className="mt-4 w-full rounded-xl bg-green-500 px-4 py-3 font-semibold text-white hover:bg-green-400 disabled:bg-slate-700"
              >
                Create Post
              </button>
            </div>
          )}
        </div>
      )}

      {postIds.length === 0 ? (
        <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
          <p className="text-slate-400">No posts created yet.</p>
        </div>
      ) : (
        <div className="space-y-6">
          {postIds.map((postId) => (
            <PostCard
              key={postId.toString()}
              postId={postId}
              isConnected={isConnected}
              isChairperson={Boolean(isChairperson)}
              connectedAddress={address}
            />
          ))}
        </div>
      )}
    </div>
  );
}

function PostCard({
  postId,
  isConnected,
  isChairperson,
  connectedAddress,
}: {
  postId: bigint;
  isConnected: boolean;
  isChairperson: boolean;
  connectedAddress: `0x${string}` | undefined;
}) {
  const [studentId, setStudentId] = useState("");
  const [proof, setProof] = useState("");
  const [delegateTo, setDelegateTo] = useState("");

  const { data: postName, refetch: refetchPost } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getPostName",
    args: [postId],
    chainId: 31337,
  });

  const { data: candidates, refetch: refetchCandidates } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getCandidates",
    args: [postId],
    chainId: 31337,
  });

  const { data: hasVoted } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "hasVoted",
    args: connectedAddress ? [connectedAddress, postId] : undefined,
    chainId: 31337,
    query: {
      enabled: Boolean(connectedAddress),
    },
  });

  const { data: result } = useReadContract({
    address: votingContractAddress,
    abi: votingAbi,
    functionName: "getElectionResult",
    args: [postId],
    chainId: 31337,
    query: {
      retry: false,
    },
  });

  const { data: hash, isPending, writeContract } = useWriteContract();

  const { isLoading: isConfirming } = useWaitForTransactionReceipt({
    hash,
  });

  const busy = isPending || isConfirming;

  function refreshData() {
    refetchPost();
    refetchCandidates();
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
      args: [studentId, proofArray, postId],
      chainId: 31337,
    });
  }

  function delegateVote() {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "delegate",
      args: [postId, delegateTo as `0x${string}`],
      chainId: 31337,
    });
  }

  function vote(candidateId: bigint) {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "vote",
      args: [postId, candidateId],
      chainId: 31337,
    });
  }

  function endVoting() {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "endVoting",
      args: [postId],
      chainId: 31337,
    });
  }

  const postCandidates = candidates as Candidate[] | undefined;

  return (
    <div className="rounded-2xl border border-slate-800 bg-slate-950 p-5">
      <p className="text-sm text-blue-300">Post ID: {postId.toString()}</p>

      <h3 className="mt-1 text-2xl font-bold text-white">
        {postName ? String(postName) : "Loading post..."}
      </h3>

      <p className="mt-2 text-sm text-slate-400">
        Connected wallet: {isConnected ? connectedAddress : "Not connected"}
      </p>

      <p className="mt-1 text-sm text-slate-400">
        Voting status: {hasVoted ? "Already voted" : "Not voted yet"}
      </p>

      <button
        onClick={refreshData}
        className="mt-4 rounded-xl border border-slate-700 px-4 py-2 text-sm font-semibold text-orange-200 hover:bg-slate-900"
      >
        Refresh This Post
      </button>

      <div className="mt-6 rounded-2xl border border-slate-800 bg-slate-900/40 p-5">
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

      <div className="mt-6 rounded-2xl border border-slate-800 bg-slate-900/40 p-5">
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

      <div className="mt-6 space-y-4">
        {postCandidates && postCandidates.length > 0 ? (
          postCandidates.map((candidate) => (
            <div
              key={candidate.id.toString()}
              className="rounded-2xl border border-slate-800 bg-slate-900 p-5"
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

                <div className="rounded-xl bg-slate-950 px-3 py-2 text-right">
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
          ))
        ) : (
          <p className="text-sm text-slate-400">No candidates found for this post.</p>
        )}
      </div>

      {result && (
        <div className="mt-6 rounded-2xl border border-yellow-500/30 bg-yellow-500/10 p-5 text-yellow-200">
          <h4 className="font-bold">Election Result</h4>
          <p className="mt-2">Winner: {String(result[0])}</p>
          <p>Votes: {String(result[1])}</p>
          <p>Tie: {result[2] ? "Yes" : "No"}</p>
        </div>
      )}

      {isChairperson && (
        <button
          onClick={endVoting}
          disabled={busy}
          className="mt-6 w-full rounded-xl bg-red-500 px-4 py-3 font-semibold text-white hover:bg-red-400 disabled:bg-slate-700"
        >
          End Voting For This Post
        </button>
      )}
    </div>
  );
}