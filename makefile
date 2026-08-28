.PHONY: update anvil deploy test test-zksync installZk

DEFAULT_ANVIL_KEY := 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80

all: clean remove install update build

clean :; forge clean 

remove :; rm -rf .gitmodules && rm -rf .git/modules/* && rm -rf lib && touch .gitmodules && git add . && git commit -m "modules"

install :; forge install

installZk :; curl -L https://raw.githubusercontent.com/matter-labs/foundry-zksync/main/install-foundry-zksync | bash

update:; forge update

build :; forge build

anvil:;  anvil -m 'test test test test test test test test test test test junk' --steps-tracing --block-time 1

deployC:; forge script script/DeployCandidateElections.s.sol:DeployCandidateElections --rpc-url http://localhost:8545  --broadcast --account account1 --sender  0x70997970C51812dc3A010C7d01b50e0d17dc79C8  -vvvv 

deployP:; forge script script/DeployProposalBallot.s.sol:DeployProposalBallot --rpc-url http://localhost:8545  --broadcast --account account2 --sender  0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC   -vvvv 

interactC:; forge script script/Interactions.s.sol:Interactions --rpc-url http://localhost:8545 --broadcast --account account1 --sender  0x70997970C51812dc3A010C7d01b50e0d17dc79C8  -vvvv 

interactP:;forge script script/Interactions.s.sol:InteractionsPoll --rpc-url http://localhost:8545 --broadcast --account account2 --sender 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC  -vvvv 


zktest :; foundryup-zksync && forge test --zksync && foundryup

test :; forge test


