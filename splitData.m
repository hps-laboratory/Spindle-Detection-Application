function [EEG_epoch,N2_num] = splitData(EEG , Stage, param)
%SPLITDATA N2と判定されたエポックのEEGを切り出す
%   N2_num : 切り出した各エポックの，元の記録でのエポック番号（睡眠段階表の行番号）

Fs_Y=param.Fs_Y;
TimeRange_Y= param.TimeRange_Y;

%StageTableのデータは'annotation'のカラムに睡眠段階が記載
N2_num = find((Stage.("annotation")== 'N2'));

EpochNum=numel(N2_num) ;  %epoch数
if EpochNum == 0
    error('SpindleAPP:noN2','睡眠段階ファイルのannotation列に"N2"がありません．');
end
if TimeRange_Y*N2_num(end)*Fs_Y > size(EEG,1)
    error('SpindleAPP:shortEEG','EEGが睡眠段階表より短いため，エポック%dを切り出せません．EDFとCSVの組合せとエポック長を確認してください．',N2_num(end));
end

EEG_epoch = cell(EpochNum,1);
for j=1:EpochNum
    StartSample=TimeRange_Y*(N2_num(j)-1)*Fs_Y+1;
    EndSample=TimeRange_Y*N2_num(j)*Fs_Y;
    EEG_epoch{j,1} = EEG(StartSample:EndSample,:);
end

end
