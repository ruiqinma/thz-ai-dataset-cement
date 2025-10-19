function interactiveGcode()
    % grblDevice = GRBLDevice('/dev/cu.usbmodem11301');
    grblDevice = GRBLDevice('COM3');
    grblDevice.queryGRBL('G90'); % Absolute coordinate mode
    disp('Enter "exit" to quit');
    disp('Enter G-code command (e.g. "G1 X10 Y10 F500"):');

    while true
        % Get user input
        command = input('> ', 's');

        % Check if exit
        if strcmpi(command, 'exit')
            break;
        end

        try
            % Execute G-code command
            grblDevice.queryGRBL(command);
            grblDevice.waitForMotionComplete();
            grblDevice.queryPosition();
        catch commandException
            % Command execution error handling
            if contains(commandException.message, 'ALARM')
                disp('Alarm triggered: May have hit limit switch or exceeded soft limits');
            else
                disp(['Command execution error: ' commandException.message]);
            end

        end

    end

end
