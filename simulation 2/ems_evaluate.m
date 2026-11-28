function T = ems_evaluate(agent)
% Mean averaged-model results on the 60 fixed test scenarios
load('ems_test_scenarios.mat','sc'); agent.UseExplorationPolicy=false; T=zeros(1,2);
for i=1:size(sc,1), A=ems_run_avg(2,sc(i,1),sc(i,2),sc(i,3),agent); T=T+[A.NetCost A.reward]/size(sc,1); end
end
