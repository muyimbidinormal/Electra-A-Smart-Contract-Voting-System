import Link from "next/link";
import ConnectWallet from "@/Components/ConnectWallet";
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

        <div className="flex flex-1 items-center justify-center text-center">
          <div>
            <p className="mb-4 inline-block rounded-full border border-blue-400/30 bg-blue-400/10 px-4 py-2 text-sm text-blue-300">
              Secure blockchain-powered school elections
            </p>

            <h2 className=" mx-auto max-w-4xl text-5xl font-extrabold leading-tight md:text-7xl">
              Transparent voting for modern schools.
            </h2>

            <p className=" mx-auto mt-6 max-w-xl text-lg leading-8 text-slate-300">
              Run fair, secure, and verifiable school elections using blockchain
              technology. Students vote once, results are transparent, and every
              election is protected.
            </p>

            <div className="mt-8 flex justify-center">
             <Link href="/elections"
              className="rounded-xl bg-blue-500  px-8 py-4 font-semibold text-white shadow-lg shadow-blue-500/30 transition hover:bg-blue-400">
                Enter Election Dashboard
              </Link>
            </div>
            <p className="mt-6 text-sm text-slate-500">Developed by MuyimbidiNormal</p>

                </div>
        </div>
      </section>
    </main>
  );
}