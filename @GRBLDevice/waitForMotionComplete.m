function waitForMotionComplete(obj)
    % waitForMotionComplete - Wait until the current motion is complete
    % Input:
    %   serialPort - Serial port object

    % Initial delay to allow motion to start
    pause(0.1);

    % Check status every 100ms
    while ~obj.isMotionComplete()
        % Check for alarm state
        response = obj.queryGRBL('?', false);

        if contains(response, 'Alarm')
            error('GRBL entered alarm state during motion');
        end

        % Wait before next check
        pause(0.1);
    end

end
