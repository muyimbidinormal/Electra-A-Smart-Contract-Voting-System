"use client";

import {
  useAccount,
  useReadContract,
  useWriteContract,
  useWaitForTransactionReceipt,
} from "wagmi";
import { votingAbi, votingContractAddress } from "@/src/contract";

const POST_ID = 0n;

export default function CandidatesList() {
  const { isConnected } = useAccount();

const {
  data: postName,
  isLoading: isLoadingPost,
  error: postError,
  refetch: refetchPostName,
} = useReadContract({
  address: votingContractAddress,
  abi: votingAbi,
  functionName: "getPostName",
  args: [POST_ID],
  chainId: 31337,
});

  const {
  data: candidates,
  isLoading: isLoadingCandidates,
  error: candidatesError,
  refetch: refetchCandidates,
} = useReadContract({
  address: votingContractAddress,
  abi: votingAbi,
  functionName: "getCandidates",
  args: [POST_ID],
  chainId: 31337,
});

  const {
    data: hash,
    isPending,
    writeContract,
  } = useWriteContract();

  const { isLoading: isConfirming, isSuccess } =
    useWaitForTransactionReceipt({
      hash,
    });

  async function handleVote(candidateId: bigint) {
    writeContract({
      address: votingContractAddress,
      abi: votingAbi,
      functionName: "vote",
      args: [POST_ID, candidateId],
    });
  }
console.log("Post Error:", postError);
console.log("Candidates Error:", candidatesError);

if (postError || candidatesError) {
  return (
    <div>
      <p>Contract read failed</p>
      <p>{postError?.message}</p>
      <p>{candidatesError?.message}</p>
    </div>
  );
}
  if (isLoadingPost || isLoadingCandidates) {
    return <p className="text-slate-400">Loading election data...</p>;
  }
console.log("Post Name:", postName);
console.log("Candidates:", candidates);
  return (
    <div className="space-y-5">
      <div>
        <p className="text-sm text-blue-300">Active Election</p>
        <h3 className="mt-1 text-2xl font-bold text-white">
          {postName}
        </h3>
      </div>

      {candidates?.map((candidate) => (
        <div
          key={candidate.id.toString()}
          className="rounded-2xl border border-slate-800 bg-slate-950 p-5"
        >
          <div className="flex items-start justify-between gap-4">
            <div>
              <h4 className="text-lg font-bold text-white">
                {candidate.name}
              </h4>

              <p className="mt-2 text-sm text-slate-400">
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
            onClick={() => handleVote(candidate.id)}
            disabled={!isConnected || isPending || isConfirming}
            className="mt-4 w-full rounded-xl bg-blue-500 px-4 py-3 font-semibold text-white transition hover:bg-blue-400 disabled:cursor-not-allowed disabled:bg-slate-700"
          >
            {!isConnected
              ? "Connect wallet to vote"
              : isPending || isConfirming
                ? "Voting..."
                : `Vote for ${candidate.name}`}
          </button>
        </div>
      ))}

      {isSuccess && (
        <button
          onClick={() => {
            refetchPostName();
            refetchCandidates();
          }}
          className="w-full rounded-xl border border-slate-700 px-4 py-3 font-semibold text-slate-200 transition hover:bg-slate-900"
        >
          Refresh results
        </button>
      )}
    </div>
  );
}