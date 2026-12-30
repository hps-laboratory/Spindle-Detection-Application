%スピンドルを検出したいEDFファイルを保存している場所
EDF_folder  = fullfile('..','EDF');
%スピンドルを検出したいデータの睡眠段階を保存している場所
%睡眠段階のファイル名はEDFのものと一致させる
Stage_csv   = fullfile('..','SleepStage');

%前処理の途中過程の保存先
EEG_mat_dir = fullfile('..','data_saved','mat_file');
Stage_mat   = fullfile('..','data_saved','SleepStage_mat');
SegmentedEEG_dir = fullfile('..','data_saved','SegmentedEEG');%全EEGからN2部分のみ切り出したEEG
SST_coeff_dir = fullfile('..','data_saved','SST-coeff');%SST係数
Feature_dir   = fullfile('..','data_saved','FeatureMatrix');
for d = {EEG_mat_dir,Stage_mat,SegmentedEEG_dir,SST_coeff_dir,Feature_dir}
    if ~isfolder(d{1}); mkdir(d{1}); end
end

params.T  = 30;
params.Fs = 200;%読み込むEDFファイルのサンプリングレートに変更
params.win_len = 0.5;
params.slide_len = 0.25;
params.rate = 0.75;
params.Fs_Y = params.Fs;
params.TimeRange_Y = params.T;
sample_per_epoch = countWindows(params);

%%
% EEGデータの読込，分割，SST，特徴抽出
%%
filelist_edf = dir(fullfile(EDF_folder,'*.edf'));
for i = 1 : length(filelist_edf)
    [~,name] = fileparts(filelist_edf(i).name);
    disp(name)

    PSGData = readEDF(fullfile(EDF_folder,filelist_edf(i).name),params);
    save(fullfile(EEG_mat_dir,[name '.mat']),'PSGData')

    StageTable = readSleep(fullfile(Stage_csv,[name '.csv']));
    save(fullfile(Stage_mat,[name '.mat']),'StageTable');

    %------C3_chanel------%
    [EEG_epoch,epochIndex] = splitData(PSGData.EEG(:,1),StageTable,params);
    save(fullfile(SegmentedEEG_dir,[name '.mat']),'EEG_epoch','epochIndex');

    % ----- SST係数の計算 ------ %
    [SST,sst_coeff,f] = computeSSTcoef(EEG_epoch,params);
    save(fullfile(SST_coeff_dir,[name '.mat']),'sst_coeff','f','-v7.3');

    % ------- SST係数を用いた特徴抽出 --------- %
    [Features,SubData] = FeatureExtraction(SST,params,EEG_epoch);
    save(fullfile(Feature_dir,[name '.mat']),'Features','SubData','epochIndex','params','-v7.3');
end

%%
%%モデルの構築
%-----アンダーサンプリングの比率を決めるパラメータの設定-------%
%今回はスピンドル10000件、ノンスピンドル70000件に不均衡を調整
Num = 10000;
u = 7;
%-----------------------------------------------------
%学習データパス
file_path = fullfile('..','FeatureMatrix_learn');
filelist = dir(fullfile(file_path,'*.mat'));
filelist(3:4) = [];
N_sub = length(filelist);
fig_savedir = 'Figure';
rng('default');

% ==== Load Data ==== %
index  = (1:1:N_sub);


% ------ create dataset and under sampling (Traindata and validation Data)
[TrainData,TrainTarget,~,~] = createDataset(file_path,filelist(index),false);
[TrainData,TrainTarget] = UnderSampling_ne(TrainData,TrainTarget,u,Num);%アンダーサンプリング

% --- RUSBoostモデルの構築 --- %
parameterlist = hyperparameters('fitcensemble',TrainData,TrainTarget,'Tree');
parameterlist = parameterlist(2:4);
parameterlist(3,1).Range = [1,300];
Optimize_options = struct('Optimizer','bayesopt','AcquisitionFunctionName','expected-improvement-per-second-plus',...
    'MaxObjectiveEvaluations',15,'UseParallel',false,'Holdout',0.3,'ShowPlots',false);
Models.RUSB_model = fitcensemble(TrainData,TrainTarget,'Method','RUSBoost',...
    'Learners','tree','RatioToSmallest',3,'OptimizeHyperparameters',parameterlist,...
    'HyperparameterOptimizationOptions',Optimize_options);
% ---


% ---スピンドルの検出--- %
for m=1:length(filelist_edf)
    [~,name] = fileparts(filelist_edf(m).name);
    %テストデータの作成
    [TestData_Y,TestData_st_Y] = createDataset_Y(Feature_dir,struct('name',[name '.mat']),false);
    load(fullfile(Feature_dir,[name '.mat']),'epochIndex');

    RUSB_estimation = predict(Models.RUSB_model,TestData_Y);

    %---------figureの保存先のディレクトリの作成----------%
    dirname = fullfile(fig_savedir,name);
    if ~isfolder(dirname); mkdir(dirname); end

    %スピンドルの検出結果の可視化
    [~,Spindle_num]= Calc_ConsufionMat(TestData_st_Y,RUSB_estimation,params,sample_per_epoch,fullfile(dirname,name),epochIndex);
end

%モデルの保存（学習データを含まないcompactモデルにする）
Models.RUSB_model = compact(Models.RUSB_model);
if ~isfolder(fullfile('..','Model')); mkdir(fullfile('..','Model')); end
save(fullfile('..','Model','models.mat'),'Models','-v7.3')
