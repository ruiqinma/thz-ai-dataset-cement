function configureGRBL(obj)
    disp('Configuring GRBL...');

    obj.queryGRBL('$X'); % unlock alarm
    % https://github.com/gnea/grbl/wiki/Grbl-v1.1-Configuration#3--direction-port-invert-mask

    obj.queryGRBL('$3=2'); % invert direction

    % X axis is currently linked to the rotation stage
    obj.queryGRBL('$100=44.4'); % X axis steps/mm
    % 400:5.55     800:11.1      1600:22.2      3200:44.4
    obj.queryGRBL('$101=44.4'); % Y axis steps/mm
    obj.queryGRBL('$102=44.4'); % Z axis steps/mm
    obj.queryGRBL('$110=2000'); % X axis max speed
    obj.queryGRBL('$111=2000'); % Y axis max speed
    obj.queryGRBL('$112=2000'); % Z axis max speed
    obj.queryGRBL('$120=30'); % X axis acceleration, mm/sec²
    obj.queryGRBL('$121=30'); % Y axis acceleration, mm/sec²
    obj.queryGRBL('$122=30'); % Z axis acceleration, mm/sec²
    obj.queryGRBL('G92.1'); % Clear all coordinate system offsets

    obj.queryGRBL('G21'); % Set motion control units to mm
    obj.queryGRBL('$13=0'); % Set report units to mm

    %% Soft limits, hard limits, homing - need to be enabled together and require three limit switches
    obj.queryGRBL('$22=0'); % 0 disable homing, 1 enable homing
    % obj.queryGRBL('$20=1'); % Enable soft limits
    % obj.queryGRBL('$130=100'); % Set X axis max travel
    % obj.queryGRBL('$131=100'); % Set Y axis max travel
    % obj.queryGRBL('$132=100'); % Set Z axis max travel
    % obj.queryGRBL('$21=1'); % Enable hard limits
    % % Execute homing operation
    % if ~homeGRBL(obj.serialPort)
    %     error('Homing operation failed, please check device');
    % end

    disp('GRBL configured!');
    % https://github.com/gnea/grbl/wiki/Grbl-v1.1-Configuration
    % disp('Current parameters:');
    % obj.queryGRBL('$$');

end
