
function [accepted, rejected, boatMask, candidates] = ...
    filter_people_candidates(J, vestMask, classMap, flight)

    J = im2double(J);

    [rows, cols, ~] = size(J);

    % Ground sampling distance (meters per pixel)
    gsd = 2 * flight.altitude_m * ...
          tand(flight.fov_deg / 2) / cols;

    %% Step 1: Identify large boat regions

    HSV = rgb2hsv(J);

    H = HSV(:,:,1);
    S = HSV(:,:,2);
    V = HSV(:,:,3);

    % Brown wooden deck candidates
    brownMask = ...
        H >= 0.04 & H <= 0.16 & ...
        S >= 0.20 & ...
        V >= 0.18 & V <= 0.87;

    % Require both boat texture and brown color
    boatSeeds = (classMap == 3) & brownMask;

    % Connect nearby deck pixels
    radius = max(1, round(0.15 / gsd));

    boatSeeds = imclose(boatSeeds, ...
                        strel('disk', radius, 0));

    % Identify connected boat regions
    [boatLabels, ~] = bwlabel(boatSeeds, 8);

    boatStats = regionprops(boatLabels, ...
                           'Area', 'BoundingBox');

    % Boats should occupy a substantial physical area
    minBoatArea = 0.5;  % square meters

    minBoatPixels = ceil(minBoatArea / gsd^2);

    boatMask = false(rows, cols);

    % Expand the bounding boxes to include boat parts
    % that Laws may classify as foam or water
    margin = round(0.15 / gsd);

    for i = 1:numel(boatStats)

        if boatStats(i).Area < minBoatPixels
            continue;
        end

        bbox = boatStats(i).BoundingBox;

        x1 = max(1, floor(bbox(1) - margin));
        y1 = max(1, floor(bbox(2) - margin));

        x2 = min(cols, ceil(bbox(1) + bbox(3) + margin));
        y2 = min(rows, ceil(bbox(2) + bbox(4) + margin));

        boatMask(y1:y2, x1:x2) = true;

    end

    %% Step 2: Identify orange connected components

    [candidateLabels, ~] = bwlabel(vestMask, 8);

    candidates = regionprops(candidateLabels, ...
        'Area', 'Centroid', 'BoundingBox', 'PixelIdxList');

    accepted = zeros(0, 2);
    rejected = zeros(0, 2);

    %% Step 3: Evaluate each candidate

    % Broad physical limits for an orange vest component
    minAreaM2 = 0.012;
    maxAreaM2 = 0.50;

    for i = 1:numel(candidates)

        areaPx = candidates(i).Area;
        center = candidates(i).Centroid;
        bbox = candidates(i).BoundingBox;

        areaM2 = areaPx * gsd^2;

        widthM = bbox(3) * gsd;
        heightM = bbox(4) * gsd;

        maxDimension = max(widthM, heightM);

        pixels = candidates(i).PixelIdxList;

        % Percentage of candidate pixels inside a boat
        boatOverlap = mean(boatMask(pixels));

        % Default decision
        isPerson = true;
        reason = 'Accepted';

        % Reject very small or very large components
        if areaM2 < minAreaM2 || areaM2 > maxAreaM2

            isPerson = false;
            reason = 'Invalid area';

        elseif maxDimension < 0.10 || maxDimension > 1.20

            isPerson = false;
            reason = 'Invalid dimensions';

        elseif boatOverlap > 0.30

            isPerson = false;
            reason = 'On a boat';

        elseif bbox(1) < 14 || bbox(2) < 14 || ...
               bbox(1) + bbox(3) > cols - 13 || ...
               bbox(2) + bbox(4) > rows - 13

            isPerson = false;
            reason = 'Too close to border';

        end

        % Save decision
        candidates(i).accepted = isPerson;
        candidates(i).reason = reason;
        candidates(i).areaM2 = areaM2;
        candidates(i).boatOverlap = boatOverlap;

        % Ignore tiny components in the visualization
        if areaPx < 3
            continue;
        end

        if isPerson
            accepted(end+1, :) = center;
        else
            rejected(end+1, :) = center;
        end

    end

end
