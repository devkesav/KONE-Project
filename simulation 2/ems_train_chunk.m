function ems_train_chunk(n)
ag=ems_train(n); T=ems_evaluate(ag); S=load('ems_checkpoint.mat','hist');
best=-inf; if isfile('ems_agent.mat'), B=load('ems_agent.mat','bestReward'); best=B.bestReward; end
if T(2)>best, emsAgent=ag; emsAgent.UseExplorationPolicy=false; bestReward=T(2); bestEpisode=numel(S.hist); save('ems_agent.mat','emsAgent','bestReward','bestEpisode','-v7.3'); end
fprintf('episodes %d | test net cost %.0f J | test reward %.3f | last-20 train reward %.2f\n',numel(S.hist),T(1),T(2),mean(S.hist(max(1,end-19):end)));
end
