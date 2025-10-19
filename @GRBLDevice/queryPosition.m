function [x, y, z] = queryPosition(obj)
    % queryPosition - Query current position of GRBL device
    % Input:
    %   serialPort - Serial port object
    % Output:
    %   x, y, z - Current position coordinates (units depend on GRBL $13 setting)

    % Use queryGRBL to get status response
    response = obj.queryGRBL('?');

    % If no response received, throw error
    if isempty(response)
        error('No GRBL status response received');
    end

    % Ensure response is a character vector
    response = char(response);

    % Find complete status response (within <> brackets)
    statusMatch = regexp(response, '<[^>]+>', 'match');

    if isempty(statusMatch)
        error('Invalid GRBL status response format');
    end

    % Use the last status response
    lastStatus = statusMatch{end};

    % Find position information (supports both MPos and WPos)
    mposMatch = regexp(lastStatus, 'MPos:(-?\d+\.\d+),(-?\d+\.\d+),(-?\d+\.\d+)', 'tokens');
    wposMatch = regexp(lastStatus, 'WPos:(-?\d+\.\d+),(-?\d+\.\d+),(-?\d+\.\d+)', 'tokens');

    if ~isempty(mposMatch)
        % Use machine coordinates
        pos = str2double(mposMatch{1});
        x = pos(1);
        y = pos(2);
        z = pos(3);
        disp(['Current machine coordinates: X=' num2str(x) ', Y=' num2str(y) ', Z=' num2str(z)]);
    elseif ~isempty(wposMatch)
        % Use work coordinates
        pos = str2double(wposMatch{1});
        x = pos(1);
        y = pos(2);
        z = pos(3);
        disp(['Current work coordinates: X=' num2str(x) ', Y=' num2str(y) ', Z=' num2str(z)]);
    else
        error('Position information not found in status response');
    end

end
