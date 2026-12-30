function [Conf_mat,Spindle_num,spindleToT] = Calc_ConsufionMat(TestData,predicted_label,params,sample_per_epoch,filename,epochIndex)
%CALC_CONSUFIONMAT 窓ごとの判定をスピンドル区間に変換し，表と図を作る
%   filename   : 図の保存先の接頭辞．省略または空の場合は図を作らない
%   epochIndex : 各フレームの，元の記録でのエポック番号（splitDataの第2出力）．省略可
%
%   Spindle_num の時刻は全て秒．
%     SpindleStartE1/EndE1   : エポック先頭からの時刻
%     SpindleStartRec/EndRec : 記録開始からの時刻（epochIndexがない場合はNaN）
%   Conf_mat は計算していない（正解ラベルを受け取らないため）．常にNaN．

if nargin < 5; filename = ''; end
nEpoch = length(predicted_label)/sample_per_epoch;
if mod(nEpoch,1) ~= 0
    error('SpindleAPP:windowCount','The number of windows (%d) is not a multiple of the windows per epoch (%d). The settings differ from those used to calculate the features.',length(predicted_label),sample_per_epoch);
end
if nargin < 6 || isempty(epochIndex); epochIndex = NaN(nEpoch,1); end

Conf_mat = NaN(2);
Spindle_num = cell(nEpoch,7);
spindleToT =0;
Fs = params.Fs;
t = 0 : 1/Fs : params.T-1/Fs;

for i =  1 :nEpoch
    tempLabel = predicted_label((i-1)*sample_per_epoch+1:i*sample_per_epoch,:);
    spindle_auto = Label2Duration_Y(tempLabel,params);

    spindle_E1 = vertcat(0,spindle_auto(:,1),0);
    SpindleStartE1 = (find(diff(spindle_E1)==1)-1)/Fs;
    SpindleEndE1   = (find(diff(spindle_E1)==-1)-2)/Fs;
    countSpindle   = length(SpindleStartE1);

    if countSpindle == 0
        SpindleStartE1 = NaN;
        SpindleEndE1   = NaN;
    end

    if ~isempty(char(filename))
        fig = figure('visible','off');
        subplot(4,1,1)
        ColorSpindleArea4MASS(TestData(i).EEG(:,1),spindle_auto,Fs);

        subplot(4,1,2)
        plot(t(1:size(TestData(i).SI,2)),TestData(i).SI)
        ylabel('SI')

        subplot(4,1,3)
        plot(t(Fs+1:end-Fs),TestData(i).SR) %SRは前後1秒を除いた区間の値
        xlim([0 params.T])
        ylabel('SR')

        subplot(4,1,4)
        plot(t(2:end-1),TestData(i).Teager)
        ylabel('TE')
        xlabel('time [s]')
        exportgraphics(fig,strcat(filename,'_',string(i),'.png'),'Resolution',300)
        close(fig)
    end

    offset = (epochIndex(i)-1)*params.T;
    Spindle_num(i,:) = {i,epochIndex(i),countSpindle,SpindleStartE1,SpindleEndE1,offset+SpindleStartE1,offset+SpindleEndE1};
    spindleToT = spindleToT + countSpindle;
end

Spindle_num = array2table(Spindle_num, ...
    'VariableNames',{'FrameNumber','EpochNumber','spindleNum','SpindleStartE1','SpindleEndE1','SpindleStartRec','SpindleEndRec'});
end
