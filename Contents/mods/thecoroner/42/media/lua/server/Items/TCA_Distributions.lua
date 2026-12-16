TCA = TCA or {};
TCA.Distributions = TCA.Distributions or {};

local D = TCA.Distributions;

D.ENTRIES = {
    { list = "MorgueTools", item = "TCA.BoneSaw", weight = 8 },
    { list = "MorgueTools", item = "TCA.BoneSawOscillating", weight = 4 },
    { list = "MorgueTools", item = "TCA.Thermometer", weight = 10 },
    { list = "MorgueTools", item = "TCA.ThermometerDigital", weight = 1 },
    { list = "MedicalStorageTools", item = "TCA.ThermometerDigital", weight = 0.5 },
    { list = "MedicalClinicTools", item = "TCA.ThermometerDigital", weight = 0.5 },
    { list = "DoctorTools", item = "TCA.ThermometerDigital", weight = 0.5 },
    { list = "NurseTools", item = "TCA.ThermometerDigital", weight = 0.5 },
    { list = "MedicalStorageTools", item = "TCA.BoneSaw", weight = 2 },
    { list = "MedicalStorageTools", item = "TCA.BoneSawOscillating", weight = 1 },
    { list = "MedicalStorageTools", item = "TCA.Thermometer", weight = 4 },
    { list = "MedicalClinicTools", item = "TCA.Thermometer", weight = 4 },
    { list = "DoctorTools", item = "TCA.Thermometer", weight = 4 },
    { list = "NurseTools", item = "TCA.Thermometer", weight = 4 },
    { list = "TestingLab", item = "TCA.Thermometer", weight = 4 },
    { list = "TestingLab", item = "TCA.BoneSaw", weight = 1 },
    { list = "UniversityStorageScience", item = "TCA.Thermometer", weight = 2 },
    { list = "UniversityStorageScience", item = "TCA.BoneSaw", weight = 1 },
    { list = "ArmyStorageMedical", item = "TCA.BoneSaw", weight = 2 },
    { list = "MorgueChemicals", item = "TCA.Formalin", weight = 10 },
    { list = "MorgueChemicals", item = "TCA.Formalin", weight = 4 },
    { list = "TestingLab", item = "TCA.Formalin", weight = 4 },
    { list = "UniversityStorageScience", item = "TCA.Formalin", weight = 4 },
    { list = "MedicalOfficeBooks", item = "TCA.ForensicsBook1", weight = 6 },
    { list = "MedicalOfficeBooks", item = "TCA.ForensicsBook2", weight = 4 },
    { list = "MedicalOfficeBooks", item = "TCA.ForensicsBook3", weight = 2 },
    { list = "BookstoreMedical", item = "TCA.ForensicsBook1", weight = 6 },
    { list = "BookstoreMedical", item = "TCA.ForensicsBook2", weight = 4 },
    { list = "BookstoreMedical", item = "TCA.ForensicsBook3", weight = 2 },
    { list = "LibraryMedical", item = "TCA.ForensicsBook1", weight = 6 },
    { list = "LibraryMedical", item = "TCA.ForensicsBook2", weight = 4 },
    { list = "LibraryMedical", item = "TCA.ForensicsBook3", weight = 2 },
    { list = "LaboratoryBooks", item = "TCA.ForensicsBook1", weight = 4 },
    { list = "LaboratoryBooks", item = "TCA.ForensicsBook2", weight = 3 },
    { list = "LaboratoryBooks", item = "TCA.ForensicsBook3", weight = 2 },
    { list = "MedicalStorageTools", item = "TCA.BloodDrawKit", weight = 4 },
    { list = "MedicalStorageTools", item = "TCA.SlideBox", weight = 4 },
    { list = "MedicalStorageTools", item = "TCA.BloodStain", weight = 2 },
    { list = "MedicalClinicTools", item = "TCA.BloodDrawKit", weight = 4 },
    { list = "MedicalClinicTools", item = "TCA.SlideBox", weight = 2 },
    { list = "MedicalClinicTools", item = "TCA.BloodStain", weight = 1 },
    { list = "DoctorTools", item = "TCA.BloodDrawKit", weight = 3 },
    { list = "DoctorTools", item = "TCA.SlideBox", weight = 1 },
    { list = "DoctorTools", item = "TCA.BloodStain", weight = 1 },
    { list = "NurseTools", item = "TCA.BloodDrawKit", weight = 4 },
    { list = "NurseTools", item = "TCA.SlideBox", weight = 1 },
    { list = "NurseTools", item = "TCA.BloodStain", weight = 1 },
    { list = "TestingLab", item = "TCA.BloodDrawKit", weight = 8 },
    { list = "TestingLab", item = "TCA.SlideBox", weight = 10 },
    { list = "TestingLab", item = "TCA.BloodStain", weight = 10 },
    { list = "UniversityStorageScience", item = "TCA.BloodDrawKit", weight = 1 },
    { list = "UniversityStorageScience", item = "TCA.SlideBox", weight = 8 },
    { list = "UniversityStorageScience", item = "TCA.BloodStain", weight = 4 },
    { list = "SchoolLab", item = "TCA.SlideBox", weight = 8 },
    { list = "SchoolLab", item = "TCA.BloodStain", weight = 3 },
    { list = "MorgueTools", item = "TCA.BloodDrawKit", weight = 6 },
    { list = "MorgueTools", item = "TCA.SlideBox", weight = 3 },
    { list = "MorgueTools", item = "TCA.BloodStain", weight = 2 },
    { list = "ArmyStorageMedical", item = "TCA.BloodDrawKit", weight = 4 },
    { list = "ArmyStorageMedical", item = "TCA.SlideBox", weight = 2 },
    { list = "ArmyStorageMedical", item = "TCA.BloodStain", weight = 2 },
    { list = "MedicalStorageTools", item = "TCA.BloodGroupKit", weight = 3 },
    { list = "MedicalClinicTools", item = "TCA.BloodGroupKit", weight = 2 },
    { list = "DoctorTools", item = "TCA.BloodGroupKit", weight = 1 },
    { list = "NurseTools", item = "TCA.BloodGroupKit", weight = 2 },
    { list = "TestingLab", item = "TCA.BloodGroupKit", weight = 8 },
    { list = "UniversityStorageScience", item = "TCA.BloodGroupKit", weight = 2 },
    { list = "SchoolLab", item = "TCA.BloodGroupKit", weight = 1 },
    { list = "MorgueTools", item = "TCA.BloodGroupKit", weight = 4 },
    { list = "ArmyStorageMedical", item = "TCA.BloodGroupKit", weight = 4 },
};

D.ROOM_ENTRIES = {
    { room = "all", container = "coffin", item = "TCA.HumanBone", weight = 6 },
    { room = "all", container = "coffin", item = "TCA.HumanBone", weight = 4 },
    { room = "all", container = "coffin", item = "TCA.HumanBone", weight = 2 },
};

function D.addEntry(entry)
    if not ProceduralDistributions or not ProceduralDistributions.list then
        return;
    end
    local dist = ProceduralDistributions.list[entry.list];
    if not dist or not dist.items then
        print("TCA: distribution list not found: " .. tostring(entry.list));
        return;
    end
    table.insert(dist.items, entry.item);
    table.insert(dist.items, entry.weight);
end

function D.addRoomEntry(entry)
    if not SuburbsDistributions then
        return;
    end
    local room = SuburbsDistributions[entry.room];
    local container = room and room[entry.container];
    if not container or not container.items then
        print("TCA: distribution container not found: " .. tostring(entry.room) .. "." .. tostring(entry.container));
        return;
    end
    table.insert(container.items, entry.item);
    table.insert(container.items, entry.weight);
end

function D.apply()
    if D.applied then
        return;
    end
    D.applied = true;
    for i = 1, #D.ENTRIES do
        D.addEntry(D.ENTRIES[i]);
    end
    for i = 1, #D.ROOM_ENTRIES do
        D.addRoomEntry(D.ROOM_ENTRIES[i]);
    end
end

Events.OnPreDistributionMerge.Add(D.apply);
