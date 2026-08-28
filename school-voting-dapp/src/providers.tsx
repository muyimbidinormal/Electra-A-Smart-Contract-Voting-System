"use client";
import {QueryClient, QueryClientProvider} from "@tanstack/react-query";
import {WagmiConfig} from "wagmi";
import {RainbowKitProvider} from "@rainbow-me/rainbowkit";
import {wagmiConfig, chains} from "./wagmi";

const queryClient = new QueryClient();

export function Providers({
    children,
}: {
  children: React.ReactNode;
}) {
  return (
    <WagmiConfig config={wagmiConfig}>
      <QueryClientProvider client={queryClient}>
        <RainbowKitProvider
          appInfo={{ appName: "School Voting DApp" }}
          initialChain={chains[0]}
        >
          {children}
        </RainbowKitProvider>
      </QueryClientProvider>
    </WagmiConfig>
  );
}