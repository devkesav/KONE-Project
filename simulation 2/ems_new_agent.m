function agent = ems_new_agent()
env=EMSAveragedEnv; rng(1);
init=rlAgentInitializationOptions('NumHiddenUnit',64);
opt=rlTD3AgentOptions('SampleTime',0.1,'DiscountFactor',0.99,'MiniBatchSize',128,'ExperienceBufferLength',1e5);
opt.ActorOptimizerOptions.LearnRate=5e-4; opt.ActorOptimizerOptions.GradientThreshold=1;
for i=1:2, opt.CriticOptimizerOptions(i).LearnRate=1e-3; opt.CriticOptimizerOptions(i).GradientThreshold=1; end
opt.ExplorationModel.StandardDeviation=0.4; opt.ExplorationModel.StandardDeviationDecayRate=1e-4;
opt.ExplorationModel.StandardDeviationMin=0.05;
agent=rlTD3Agent(getObservationInfo(env),getActionInfo(env),init,opt);
end
