function emsAgent = ems_train(nEpisodes)
% Train (or continue training) the TD3 agent on the averaged model, saving a checkpoint
if isfile('ems_checkpoint.mat')
    S=load('ems_checkpoint.mat'); emsAgent=S.emsAgent; hist=S.hist;
else
    emsAgent=ems_new_agent(); hist=zeros(0,1); rng(3);
end
env=EMSAveragedEnv;
opt=rlTrainingOptions('MaxEpisodes',nEpisodes,'MaxStepsPerEpisode',150,'Plots','none','Verbose',false,'StopTrainingCriteria','none');
r=train(emsAgent,env,opt); hist=[hist; r.EpisodeReward(:)];
save('ems_checkpoint.mat','emsAgent','hist','-v7.3');
end
