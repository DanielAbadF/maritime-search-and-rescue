
function people = pixels_to_world(centers, flight, imageSize)

    rows = imageSize(1);
    cols = imageSize(2);

    % Ground sampling distance (meters per pixel)
    gsd = 2 * flight.altitude_m * ...
          tand(flight.fov_deg / 2) / cols;

    % Image center
    cx = (cols + 1) / 2;
    cy = (rows + 1) / 2;

    % Pixel coordinates
    col = centers(:,1);
    row = centers(:,2);

    % Displacement relative to the drone
    forward = (cy - row) * gsd;
    right = (col - cx) * gsd;

    % Drone heading, clockwise from north
    h = flight.heading_deg;

    % Convert to north/east coordinates
    north = flight.north_m ...
          + forward * cosd(h) ...
          - right * sind(h);

    east = flight.east_m ...
         + forward * sind(h) ...
         + right * cosd(h);

    % One row per detected person
    people = [north, east];

end
