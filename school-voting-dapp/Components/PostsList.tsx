"use client";

import { useState } from "react";
import { useAccount } from "wagmi";

const mockPosts = [
  {
    id: 0,
    name: "Head Prefect",
    candidates: [
      { id: 0, name: "Alice Namatovu", votes: 12 },
      { id: 1, name: "Brian Kato", votes: 8 },
    ],
  },
  {
    id: 1,
    name: "Sports Prefect",
    candidates: [
      { id: 0, name: "Daniel Okello", votes: 15 },
      { id: 1, name: "Sarah Nakimuli", votes: 10 },
    ],
  },
  {
    id: 2,
    name: "Entertainment Prefect",
    candidates: [
      { id: 0, name: "Joshua Ssembatya", votes: 6 },
      { id: 1, name: "Mercy Atim", votes: 14 },
    ],
  },
];

export default function PostsList() {
  const { address, isConnected } = useAccount();

  const [votedPosts, setVotedPosts] = useState<number[]>([]);
  const [loadingVote, setLoadingVote] = useState<string | null>(null);
  const [message, setMessage] = useState<{
    type: "success" | "error";
    text: string;
  } | null>(null);

  function handleVote(postId: number, candidateId: number, candidateName: string) {
    if (!isConnected) {
      setMessage({
        type: "error",
        text: "Please connect your wallet before voting.",
      });
      return;
    }

    if (votedPosts.includes(postId)) {
      setMessage({
        type: "error",
        text: "You have already voted for this post.",
      });
      return;
    }

    const voteKey = `${postId}-${candidateId}`;
    setLoadingVote(voteKey);
    setMessage(null);

    setTimeout(() => {
      setVotedPosts((prev) => [...prev, postId]);
      setLoadingVote(null);
      setMessage({
        type: "success",
        text: `Vote cast successfully for ${candidateName}.`,
      });
    }, 1200);
  }

  return (
    <section className="mt-10 w-full">
      <div className="mb-8 text-center">
        <h2 className="text-3xl font-bold mb-3">Available Election Posts</h2>

        {isConnected ? (
          <p className="text-green-400">
            Connected: {address?.slice(0, 6)}...{address?.slice(-4)}
          </p>
        ) : (
          <p className="text-yellow-400">
            Connect your wallet to vote in the election.
          </p>
        )}
      </div>

      {message && (
        <div
          className={`mb-6 rounded-xl border px-5 py-4 text-center font-medium ${
            message.type === "success"
              ? "border-green-500/40 bg-green-500/10 text-green-300"
              : "border-red-500/40 bg-red-500/10 text-red-300"
          }`}
        >
          {message.text}
        </div>
      )}

      <div className="grid md:grid-cols-2 gap-6">
        {mockPosts.map((post) => {
          const alreadyVoted = votedPosts.includes(post.id);

          return (
            <div
              key={post.id}
              className="bg-slate-900 border border-slate-800 rounded-2xl p-6 shadow-lg"
            >
              <div className="flex items-center justify-between mb-5">
                <h3 className="text-2xl font-bold">{post.name}</h3>

                {alreadyVoted && (
                  <span className="text-xs bg-green-500/10 text-green-300 border border-green-500/30 px-3 py-1 rounded-full">
                    Completed
                  </span>
                )}
              </div>

              <div className="space-y-4">
                {post.candidates.map((candidate) => {
                  const voteKey = `${post.id}-${candidate.id}`;
                  const isLoading = loadingVote === voteKey;

                  return (
                    <div
                      key={candidate.id}
                      className="bg-slate-800 rounded-xl p-4 flex items-center justify-between gap-4 border border-slate-700"
                    >
                      <div>
                        <p className="font-semibold">{candidate.name}</p>
                        <p className="text-sm text-slate-400">
                          Votes: {candidate.votes}
                        </p>
                      </div>

                      <button
                        onClick={() =>
                          handleVote(post.id, candidate.id, candidate.name)
                        }
                        disabled={!isConnected || alreadyVoted || isLoading}
                        className={`min-w-24 px-4 py-2 rounded-lg font-semibold transition ${
                          !isConnected || alreadyVoted
                            ? "bg-slate-700 cursor-not-allowed text-slate-400"
                            : "bg-blue-600 hover:bg-blue-700 text-white"
                        }`}
                      >
                        {isLoading
                          ? "Voting..."
                          : alreadyVoted
                          ? "Voted"
                          : "Vote"}
                      </button>
                    </div>
                  );
                })}
              </div>
            </div>
          );
        })}
      </div>
    </section>
  );
}