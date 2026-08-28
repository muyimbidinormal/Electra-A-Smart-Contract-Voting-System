import { getDefaultConfig } from "@rainbow-me/rainbowkit";
import { defineChain } from "viem";

export const anvil = defineChain({
  id: 31337,
  name: "Anvil Local",
  nativeCurrency: {
    decimals: 18,
    name: "Ether",
    symbol: "ETH",
  },
  rpcUrls: {
    default: {
      http: ["http://127.0.0.1:8545"],
    },
  },
});

export const chains = [anvil] as const;

export const wagmiConfig = getDefaultConfig({
  appName: "School Voting DApp",
  projectId: "6a94dfec52375efe809d5d872ac75b7f",
  chains: [anvil],
  ssr: false,
});