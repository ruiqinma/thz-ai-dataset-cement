function response = queryGRBL(obj, command, verbose)
    % queryGRBL - Send commands to GRBL and get response
    % Input:
    %   serialPort - Serial port object
    %   command - Command string to send
    %   verbose - Print logs or not (optional, default true)
    % Output:
    %   response - GRBL response string

    % If verbose parameter is not provided, default to false
    if nargin < 3
        verbose = false;
    end

    % Check if it's a realtime command (single character special command)
    isRealTimeCmd = (length(command) == 1) && ...
        (command == '?' || command == '!' || command == '~');

    if isRealTimeCmd
        % Realtime commands don't need buffer clearing
        write(obj.serialPort, command, 'char');

        if verbose
            disp(['Sending realtime command: ' command]);
        end

        pause(0.1); % Wait for response
    else
        % Non-realtime commands need buffer clearing and carriage return
        flush(obj.serialPort);
        writeline(obj.serialPort, command);

        if verbose
            disp(['Sending command: ' command]);
        end

        pause(0.2); % Wait longer for ok response
    end

    % Read response
    response = [];
    timeout = 0.5; % Timeout duration
    startTime = tic;

    while isempty(response) && (toc(startTime) < timeout)

        if obj.serialPort.NumBytesAvailable > 0
            numBytes = obj.serialPort.NumBytesAvailable;
            data = read(obj.serialPort, numBytes, 'char');
            response = [response, char(data)];
        end

        pause(0.01);
    end

    % If no response received, return empty string
    if isempty(response)
        response = '';

        if verbose

            if isRealTimeCmd
                warning('No response received for realtime command');
            else
                warning('No response received for command');
            end

        end

    else
        % Print response
        if isRealTimeCmd

            if verbose
                disp(['Received realtime response: ' response]);
            end

        else
            % Only check 'ok' response for non-realtime commands
            if ~contains(response, 'ok')

                if verbose
                    warning('Response does not contain ok');
                end

            end

            if verbose
                disp(['Received response: ' response]);
            end

        end

    end

end
