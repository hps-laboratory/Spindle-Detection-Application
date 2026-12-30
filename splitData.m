function [EEG_epoch,N2_num] = splitData(EEG , Stage, param)
%SPLITDATA N2と判定されたエポックのEEGを切り出す
%   N2_num : 切り出した各エポックの，元の記録でのエポック番号（睡眠段階表の行番号）

Fs_Y=param.Fs_Y;
TimeRange_Y= param.TimeRange_Y;

%StageTableのデータは'annotation'のカラムに睡眠段階が記載
N2_num = find((Stage.("annotation")== 'N2'));

EpochNum=numel(N2_num) ;  %epoch数
if EpochNum == 0
    error('SpindleAPP:noN2','The annotation column of the sleep stage file contains no "N2".');
end
if TimeRange_Y*N2_num(end)*Fs_Y > size(EEG,1)
    error('SpindleAPP:shortEEG','Epoch %d cannot be extracted because the EEG is shorter than the sleep stage file. Check that the EDF and CSV files match and that the epoch length is correct.',N2_num(end));
end

EEG_epoch = cell(EpochNum,1);
for j=1:EpochNum
    StartSample=TimeRange_Y*(N2_num(j)-1)*Fs_Y+1;
    EndSample=TimeRange_Y*N2_num(j)*Fs_Y;
    EEG_epoch{j,1} = EEG(StartSample:EndSample,:);
end

end
