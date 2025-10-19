function connectGRBLDevice(obj)
    obj.serialPort = serialport(obj.serialPortName, 115200);
    configureTerminator(obj.serialPort, "CR");
    flush(obj.serialPort);
    pause(2);
    response = obj.queryGRBL('?');

    if isempty(response)
        error('No response for testing communication, check mcu connection');
    end

    disp('Grbl Device Conncected!');

end
