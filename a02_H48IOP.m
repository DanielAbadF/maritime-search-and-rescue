
clear;
close all;
clc;

%% Project paths

root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'functions'));

%% Load training textures

water = imread(fullfile(root, 'input', 'train', 'water.png'));
foam  = imread(fullfile(root, 'input', 'train', 'foam.png'));
boat  = imread(fullfile(root, 'input', 'train', 'boat.png'));

textures = {water, foam, boat};

%% Load flight log

T = readtable(fullfile(root, 'input', 'flight_log.csv'));

nFrames = height(T);

estimatedLengths = zeros(nFrames, 1);
peoplePerFrame = zeros(nFrames, 1);

% All detections before merging
allPositions = zeros(0, 2);
allFrameNames = strings(0, 1);

%% Process every image

for i = 1:nFrames

    filename = char(string(T.file(i)));

    fprintf('\n================================\n');
    fprintf('Processing %s (%d/%d)\n', ...
        filename, i, nFrames);
    fprintf('================================\n');

    I = imread(fullfile(root, 'input', filename));

    flight = table2struct(T(i, :));

    % Complete processing pipeline
    [people, L] = find_people(I, flight, textures);

    % Store results
    estimatedLengths(i) = L;
    peoplePerFrame(i) = size(people, 1);

    allPositions = [allPositions; people];

    allFrameNames = [
        allFrameNames;
        repmat(string(filename), size(people, 1), 1)
    ];

end

%% Print per-frame summary

fprintf('\n========== FRAME SUMMARY ==========\n');

frameSummary = table( ...
    string(T.file), ...
    estimatedLengths, ...
    peoplePerFrame, ...
    'VariableNames', {'Frame', 'BlurLength', 'Detections'});

disp(frameSummary);

fprintf('Total detections before merging: %d\n', ...
    size(allPositions, 1));

%% Merge detections closer than 1.5 meters

mergeDistance = 1.5;

nDetections = size(allPositions, 1);

visited = false(nDetections, 1);

mergedPositions = zeros(0, 2);
mergedPhotos = strings(0, 1);

for i = 1:nDetections

    if visited(i)
        continue;
    end

    % Start a new group
    members = i;
    queue = i;

    visited(i) = true;

    % Find all connected detections within 1.5 m
    while ~isempty(queue)

        current = queue(1);
        queue(1) = [];

        differences = allPositions - allPositions(current, :);

        distancesSquared = sum(differences.^2, 2);

        neighbors = find( ...
            distancesSquared <= mergeDistance^2 & ~visited);

        visited(neighbors) = true;

        members = [members; neighbors];
        queue = [queue; neighbors];

    end

    % Average all detections belonging to the same person
    mergedPositions(end+1, :) = ...
        mean(allPositions(members, :), 1);

    % Record the photos where the person appeared
    photos = unique(allFrameNames(members), 'stable');

    mergedPhotos(end+1, 1) = strjoin(photos, ', ');

end

%% Print final people table

fprintf('\n========== FINAL PEOPLE ==========\n');

nPeople = size(mergedPositions, 1);

fprintf('Unique people detected: %d\n', nPeople);

personId = (1:nPeople)';

results = table( ...
    personId, ...
    mergedPositions(:,1), ...
    mergedPositions(:,2), ...
    mergedPhotos, ...
    'VariableNames', ...
    {'Person', 'North_m', 'East_m', 'Photos'});

disp(results);

%% Draw search area map

figure('Name', 'Maritime Search Area', ...
       'NumberTitle', 'off');

hold on;

% Draw the footprint of every photograph
for i = 1:nFrames

    altitude = T.altitude_m(i);
    fov = T.fov_deg(i);
    heading = T.heading_deg(i);

    % Ground width covered by the image
    groundWidth = 2 * altitude * tand(fov / 2);
    halfWidth = groundWidth / 2;

    % Four corners in image-relative coordinates
    forward = [-halfWidth, -halfWidth, ...
                halfWidth,  halfWidth];

    right = [-halfWidth, halfWidth, ...
              halfWidth, -halfWidth];

    % Rotate into north/east coordinates
    north = T.north_m(i) ...
          + forward * cosd(heading) ...
          - right * sind(heading);

    east = T.east_m(i) ...
         + forward * sind(heading) ...
         + right * cosd(heading);

    p = patch(east, north, [0.8 0.8 0.8], ...
        'FaceAlpha', 0.12, ...
        'EdgeColor', [0.6 0.6 0.6], ...
        'LineWidth', 1);

    if i == 1
        hFootprint = p;
    end

end

% Drone positions
hDrone = plot(T.east_m, T.north_m, 'k.', ...
    'MarkerSize', 12);

% Raw detections before merging
hRaw = plot(allPositions(:,2), allPositions(:,1), 'x', ...
    'Color', [1 0.5 0], ...
    'MarkerSize', 9, ...
    'LineWidth', 1.5);

% Merged people
hMerged = plot(mergedPositions(:,2), ...
               mergedPositions(:,1), 'ro', ...
    'MarkerSize', 10, ...
    'LineWidth', 2);

% Person numbers
for i = 1:nPeople

    text(mergedPositions(i,2) + 0.5, ...
         mergedPositions(i,1) + 0.5, ...
         num2str(i), ...
         'Color', 'r', ...
         'FontWeight', 'bold');

end

xlabel('East [m]');
ylabel('North [m]');

title(sprintf('Maritime Search Area - %d People', nPeople));

axis equal;
grid on;

legend([hFootprint, hDrone, hRaw, hMerged], ...
    {'Photo footprints', 'Drone positions', ...
     'Raw detections', 'Merged people'}, ...
    'Location', 'bestoutside');

hold off;
