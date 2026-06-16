import ConnectWallet from "@/Components/ConnectWallet";
import PostsList from "@/Components/PostsList";
import ElectionDashboard from "@/Components/ElectionDashboard";
export default function Home() {
  return (
    <main className="min-h-screen bg-slate-950 text-white">
      <section className="mx-auto flex min-h-screen max-w-7xl flex-col px-6 py-8">
        <nav className="flex items-center justify-between">
          <h1 className="text-xl font-bold tracking-tight">
            School<span className="text-blue-400">Vote</span>
          </h1>

          <ConnectWallet />
        </nav>

        <div className="grid flex-1 items-center gap-12 py-20 lg:grid-cols-2">
          <div>
            <p className="mb-4 inline-block rounded-full border border-blue-400/30 bg-blue-400/10 px-4 py-2 text-sm text-blue-300">
              Secure blockchain-powered school elections
            </p>

            <h2 className="max-w-3xl text-5xl font-extrabold leading-tight md:text-6xl">
              Transparent voting for modern schools.
            </h2>

            <p className="mt-6 max-w-xl text-lg leading-8 text-slate-300">
              Run fair, secure, and verifiable school elections using blockchain
              technology. Students vote once, results are transparent, and every
              election is protected.(Developed by MuyimbidiNormal)
            </p>

            <div className="mt-8 flex flex-wrap gap-4">
              <button className="rounded-xl bg-blue-500 px-6 py-3 font-semibold text-white shadow-lg shadow-blue-500/30 transition hover:bg-blue-400">
                View Elections
              </button>

              <button className="rounded-xl border border-slate-700 px-6 py-3 font-semibold text-slate-200 transition hover:bg-slate-900">
                Learn More
              </button>
            </div>

            <div className="mt-10 grid max-w-lg grid-cols-3 gap-4">
              <div>
                <p className="text-3xl font-bold">100%</p>
                <p className="text-sm text-slate-400">Transparent</p>
              </div>
              <div>
                <p className="text-3xl font-bold">1</p>
                <p className="text-sm text-slate-400">Vote per student</p>
              </div>
              <div>
                <p className="text-3xl font-bold">24/7</p>
                <p className="text-sm text-slate-400">Result access</p>
              </div>
            </div>
          </div>

          <div className="rounded-3xl border border-slate-800 bg-slate-900/70 p-6 shadow-2xl">
            <div className="rounded-2xl bg-slate-950 p-6">
              <p className="text-sm font-medium text-blue-300">
                Active Election
              </p>

              <h3 className="mt-3 text-2xl font-bold">
                Student Guild President
              </h3>

              <p className="mt-3 text-slate-400">
                Connect your wallet to view candidates and cast your vote
                securely on Anvil local network.
              </p>

             <div className="mt-6">
  <ElectionDashboard />
</div>
            </div>
          </div>
        </div>

        <section className="grid gap-4 pb-10 md:grid-cols-3">
          <div className="rounded-2xl border border-slate-800 bg-slate-900 p-6">
            <h3 className="font-bold">Secure Voting</h3>
            <p className="mt-2 text-sm text-slate-400">
              Wallet-based voting helps prevent duplicate votes.
            </p>
          </div>

          <div className="rounded-2xl border border-slate-800 bg-slate-900 p-6">
            <h3 className="font-bold">Transparent Results</h3>
            <p className="mt-2 text-sm text-slate-400">
              Election results can be verified publicly on-chain.
            </p>
          </div>

          <div className="rounded-2xl border border-slate-800 bg-slate-900 p-6">
            <h3 className="font-bold">School Friendly</h3>
            <p className="mt-2 text-sm text-slate-400">
              Simple interface designed for students and administrators.
            </p>
          </div>
        </section>
      </section>
    </main>
  );
}