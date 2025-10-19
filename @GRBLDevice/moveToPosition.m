function moveToPosition(obj, x, y, z, speed)
    % moveToPosition - Move to absolute position
    % Input:
    %   serialPort - Serial port object
    %   x, y, z - Target position coordinates
    %   speed - Feed rate (optional, default 2000)

    % Format command with 3 decimal places
    command = sprintf('G1 X%.3f Y%.3f Z%.3f F%.0f', x, y, z, speed);

    % Send command to GRBL
    response = obj.queryGRBL(command, false);

    % Check if command was accepted
    if isempty(response) || ~contains(response, 'ok')
        error('Move command was not acknowledged by GRBL');
    end

end
