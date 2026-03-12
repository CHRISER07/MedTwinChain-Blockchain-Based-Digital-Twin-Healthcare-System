package main

import (
	"encoding/json"
	"fmt"
	"time"

	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)

// MedTwinChaincode provides functions for managing healthcare data
type MedTwinChaincode struct {
	contractapi.Contract
}

// Patient represents a patient in the system
type Patient struct {
	PatientID     string    `json:"patientID"`
	Name          string    `json:"name"`
	DateOfBirth   string    `json:"dateOfBirth"`
	Gender        string    `json:"gender"`
	Phone         string    `json:"phone"`
	Email         string    `json:"email"`
	MedTwinID     string    `json:"medTwinID"`
	ConsentGiven  bool      `json:"consentGiven"`
	RegisteredBy  string    `json:"registeredBy"`
	AccessList    []string  `json:"accessList"` // List of provider IDs with access
	CreatedAt     time.Time `json:"createdAt"`
	UpdatedAt     time.Time `json:"updatedAt"`
	DocType       string    `json:"docType"`
}

// MedicalRecord represents a medical record
type MedicalRecord struct {
	RecordID       string    `json:"recordID"`
	PatientID      string    `json:"patientID"`
	DoctorID       string    `json:"doctorID"`
	HospitalID     string    `json:"hospitalID"`
	RecordType     string    `json:"recordType"` // diagnosis/lab/prescription/imaging
	Diagnosis      string    `json:"diagnosis"`
	TreatmentPlan  string    `json:"treatmentPlan"`
	LabResults     string    `json:"labResults"`
	ImagingHash    string    `json:"imagingHash"` // IPFS hash
	Prescription   string    `json:"prescription"`
	Timestamp      time.Time `json:"timestamp"`
	AccessLog      []Access  `json:"accessLog"`
	DocType        string    `json:"docType"`
}

// DigitalTwin represents a MedTwin digital twin
type DigitalTwin struct {
	TwinID              string            `json:"twinID"`
	PatientID           string            `json:"patientID"`
	ModelVersion        string            `json:"modelVersion"`
	SimulationHash      string            `json:"simulationHash"` // IPFS hash
	RiskPredictions     map[string]string `json:"riskPredictions"`
	AIModelMetadata     string            `json:"aiModelMetadata"`
	LastUpdated         time.Time         `json:"lastUpdated"`
	UpdatedBy           string            `json:"updatedBy"`
	VersionHistory      []TwinVersion     `json:"versionHistory"`
	DocType             string            `json:"docType"`
}

// TwinVersion tracks version history
type TwinVersion struct {
	Version     string    `json:"version"`
	UpdatedBy   string    `json:"updatedBy"`
	UpdatedAt   time.Time `json:"updatedAt"`
	SimHash     string    `json:"simHash"`
}

// InsuranceClaim represents an insurance claim
type InsuranceClaim struct {
	ClaimID      string    `json:"claimID"`
	PatientID    string    `json:"patientID"`
	RecordIDs    []string  `json:"recordIDs"`
	ClaimAmount  float64   `json:"claimAmount"`
	Status       string    `json:"status"` // submitted/approved/rejected/pending
	SubmittedBy  string    `json:"submittedBy"`
	ReviewedBy   string    `json:"reviewedBy"`
	SubmittedAt  time.Time `json:"submittedAt"`
	ReviewedAt   time.Time `json:"reviewedAt"`
	Comments     string    `json:"comments"`
	DocType      string    `json:"docType"`
}

// HealthcareProvider represents a hospital, clinic, or doctor
type HealthcareProvider struct {
	ProviderID     string    `json:"providerID"`
	Name           string    `json:"name"`
	Type           string    `json:"type"` // hospital/clinic/doctor
	Specialization string    `json:"specialization"`
	LicenseNumber  string    `json:"licenseNumber"`
	OrganizationMSP string   `json:"organizationMSP"`
	RegisteredAt   time.Time `json:"registeredAt"`
	DocType        string    `json:"docType"`
}

// Access represents an access log entry
type Access struct {
	AccessedBy string    `json:"accessedBy"`
	AccessedAt time.Time `json:"accessedAt"`
	Purpose    string    `json:"purpose"`
}

// GetTxTimestamp returns deterministic timestamp from transaction
func GetTxTimestamp(ctx contractapi.TransactionContextInterface) time.Time {
	txTimestamp, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
		return time.Time{}
	}
	return time.Unix(txTimestamp.Seconds, int64(txTimestamp.Nanos))
}

// ============ PATIENT OPERATIONS ============

// RegisterPatient registers a new patient
func (s *MedTwinChaincode) RegisterPatient(ctx contractapi.TransactionContextInterface, 
	patientID, name, dob, gender, phone, email, registeredBy string) error {
	
	// Check if patient already exists
	exists, err := s.PatientExists(ctx, patientID)
	if err != nil {
		return err
	}
	if exists {
		return fmt.Errorf("patient %s already exists", patientID)
	}

	txTime := GetTxTimestamp(ctx)
	
	patient := Patient{
		PatientID:    patientID,
		Name:         name,
		DateOfBirth:  dob,
		Gender:       gender,
		Phone:        phone,
		Email:        email,
		MedTwinID:    "",
		ConsentGiven: false,
		RegisteredBy: registeredBy,
		AccessList:   []string{registeredBy},
		CreatedAt:    txTime,
		UpdatedAt:    txTime,
		DocType:      "patient",
	}

	patientJSON, err := json.Marshal(patient)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(patientID, patientJSON)
}

// GetPatient retrieves a patient record
func (s *MedTwinChaincode) GetPatient(ctx contractapi.TransactionContextInterface, patientID string) (*Patient, error) {
	patientJSON, err := ctx.GetStub().GetState(patientID)
	if err != nil {
		return nil, fmt.Errorf("failed to read patient: %v", err)
	}
	if patientJSON == nil {
		return nil, fmt.Errorf("patient %s does not exist", patientID)
	}

	var patient Patient
	err = json.Unmarshal(patientJSON, &patient)
	if err != nil {
		return nil, err
	}

	// Log access
	s.logAccess(ctx, patientID)

	return &patient, nil
}

// UpdatePatient updates patient information
func (s *MedTwinChaincode) UpdatePatient(ctx contractapi.TransactionContextInterface,
	patientID, name, phone, email string) error {
	
	patient, err := s.GetPatient(ctx, patientID)
	if err != nil {
		return err
	}

	patient.Name = name
	patient.Phone = phone
	patient.Email = email
	patient.UpdatedAt = GetTxTimestamp(ctx)

	patientJSON, err := json.Marshal(patient)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(patientID, patientJSON)
}

// GrantAccess grants a provider access to patient data
func (s *MedTwinChaincode) GrantAccess(ctx contractapi.TransactionContextInterface,
	patientID, providerID string) error {
	
	patient, err := s.GetPatient(ctx, patientID)
	if err != nil {
		return err
	}

	// Check if already granted
	for _, id := range patient.AccessList {
		if id == providerID {
			return fmt.Errorf("access already granted to %s", providerID)
		}
	}

	patient.AccessList = append(patient.AccessList, providerID)
	patient.UpdatedAt = GetTxTimestamp(ctx)

	patientJSON, err := json.Marshal(patient)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(patientID, patientJSON)
}

// RevokeAccess revokes provider access
func (s *MedTwinChaincode) RevokeAccess(ctx contractapi.TransactionContextInterface,
	patientID, providerID string) error {
	
	patient, err := s.GetPatient(ctx, patientID)
	if err != nil {
		return err
	}

	// Remove from access list
	newList := []string{}
	for _, id := range patient.AccessList {
		if id != providerID {
			newList = append(newList, id)
		}
	}

	patient.AccessList = newList
	patient.UpdatedAt = GetTxTimestamp(ctx)

	patientJSON, err := json.Marshal(patient)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(patientID, patientJSON)
}

// ============ MEDICAL RECORD OPERATIONS ============

// CreateMedicalRecord creates a new medical record
func (s *MedTwinChaincode) CreateMedicalRecord(ctx contractapi.TransactionContextInterface,
	recordID, patientID, doctorID, hospitalID, recordType, diagnosis, treatment, labResults, imagingHash, prescription string) error {
	
	exists, err := s.RecordExists(ctx, recordID)
	if err != nil {
		return err
	}
	if exists {
		return fmt.Errorf("record %s already exists", recordID)
	}

	record := MedicalRecord{
		RecordID:      recordID,
		PatientID:     patientID,
		DoctorID:      doctorID,
		HospitalID:    hospitalID,
		RecordType:    recordType,
		Diagnosis:     diagnosis,
		TreatmentPlan: treatment,
		LabResults:    labResults,
		ImagingHash:   imagingHash,
		Prescription:  prescription,
		Timestamp:     GetTxTimestamp(ctx),
		AccessLog:     []Access{},
		DocType:       "medicalrecord",
	}

	recordJSON, err := json.Marshal(record)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(recordID, recordJSON)
}

// GetMedicalRecord retrieves a medical record
func (s *MedTwinChaincode) GetMedicalRecord(ctx contractapi.TransactionContextInterface, recordID string) (*MedicalRecord, error) {
	recordJSON, err := ctx.GetStub().GetState(recordID)
	if err != nil {
		return nil, fmt.Errorf("failed to read record: %v", err)
	}
	if recordJSON == nil {
		return nil, fmt.Errorf("record %s does not exist", recordID)
	}

	var record MedicalRecord
	err = json.Unmarshal(recordJSON, &record)
	if err != nil {
		return nil, err
	}

	return &record, nil
}

// QueryRecordsByPatient retrieves all records for a patient
func (s *MedTwinChaincode) QueryRecordsByPatient(ctx contractapi.TransactionContextInterface, patientID string) ([]*MedicalRecord, error) {
	queryString := fmt.Sprintf(`{"selector":{"docType":"medicalrecord","patientID":"%s"}}`, patientID)
	return s.getQueryResultForRecords(ctx, queryString)
}

// ============ DIGITAL TWIN OPERATIONS ============

// CreateDigitalTwin initializes a digital twin for a patient
func (s *MedTwinChaincode) CreateDigitalTwin(ctx contractapi.TransactionContextInterface,
	twinID, patientID, modelVersion, simulationHash, aiMetadata, updatedBy string, riskPredictions map[string]string) error {
	
	exists, err := s.TwinExists(ctx, twinID)
	if err != nil {
		return err
	}
	if exists {
		return fmt.Errorf("twin %s already exists", twinID)
	}

	txTime := GetTxTimestamp(ctx)

	twin := DigitalTwin{
		TwinID:          twinID,
		PatientID:       patientID,
		ModelVersion:    modelVersion,
		SimulationHash:  simulationHash,
		RiskPredictions: riskPredictions,
		AIModelMetadata: aiMetadata,
		LastUpdated:     txTime,
		UpdatedBy:       updatedBy,
		VersionHistory:  []TwinVersion{},
		DocType:         "digitaltwin",
	}

	// Add first version
	twin.VersionHistory = append(twin.VersionHistory, TwinVersion{
		Version:   modelVersion,
		UpdatedBy: updatedBy,
		UpdatedAt: txTime,
		SimHash:   simulationHash,
	})

	twinJSON, err := json.Marshal(twin)
	if err != nil {
		return err
	}

	// Update patient with twin ID
	patient, err := s.GetPatient(ctx, patientID)
	if err != nil {
		return err
	}
	patient.MedTwinID = twinID
	patientJSON, _ := json.Marshal(patient)
	ctx.GetStub().PutState(patientID, patientJSON)

	return ctx.GetStub().PutState(twinID, twinJSON)
}

// UpdateTwinSimulation updates digital twin simulation
func (s *MedTwinChaincode) UpdateTwinSimulation(ctx contractapi.TransactionContextInterface,
	twinID, newSimHash, newVersion, updatedBy string, newRiskPredictions map[string]string) error {
	
	twin, err := s.GetDigitalTwin(ctx, twinID)
	if err != nil {
		return err
	}

	txTime := GetTxTimestamp(ctx)

	twin.SimulationHash = newSimHash
	twin.ModelVersion = newVersion
	twin.RiskPredictions = newRiskPredictions
	twin.LastUpdated = txTime
	twin.UpdatedBy = updatedBy

	// Add to version history
	twin.VersionHistory = append(twin.VersionHistory, TwinVersion{
		Version:   newVersion,
		UpdatedBy: updatedBy,
		UpdatedAt: txTime,
		SimHash:   newSimHash,
	})

	twinJSON, err := json.Marshal(twin)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(twinID, twinJSON)
}

// GetDigitalTwin retrieves a digital twin
func (s *MedTwinChaincode) GetDigitalTwin(ctx contractapi.TransactionContextInterface, twinID string) (*DigitalTwin, error) {
	twinJSON, err := ctx.GetStub().GetState(twinID)
	if err != nil {
		return nil, fmt.Errorf("failed to read twin: %v", err)
	}
	if twinJSON == nil {
		return nil, fmt.Errorf("twin %s does not exist", twinID)
	}

	var twin DigitalTwin
	err = json.Unmarshal(twinJSON, &twin)
	if err != nil {
		return nil, err
	}

	return &twin, nil
}

// ============ INSURANCE OPERATIONS ============

// SubmitClaim submits an insurance claim
func (s *MedTwinChaincode) SubmitClaim(ctx contractapi.TransactionContextInterface,
	claimID, patientID, submittedBy string, recordIDs []string, claimAmount float64) error {
	
	exists, err := s.ClaimExists(ctx, claimID)
	if err != nil {
		return err
	}
	if exists {
		return fmt.Errorf("claim %s already exists", claimID)
	}

	claim := InsuranceClaim{
		ClaimID:     claimID,
		PatientID:   patientID,
		RecordIDs:   recordIDs,
		ClaimAmount: claimAmount,
		Status:      "submitted",
		SubmittedBy: submittedBy,
		SubmittedAt: GetTxTimestamp(ctx),
		DocType:     "insuranceclaim",
	}

	claimJSON, err := json.Marshal(claim)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(claimID, claimJSON)
}

// ApproveClaim approves an insurance claim
func (s *MedTwinChaincode) ApproveClaim(ctx contractapi.TransactionContextInterface,
	claimID, reviewedBy, comments string) error {
	
	claim, err := s.GetClaim(ctx, claimID)
	if err != nil {
		return err
	}

	claim.Status = "approved"
	claim.ReviewedBy = reviewedBy
	claim.ReviewedAt = GetTxTimestamp(ctx)
	claim.Comments = comments

	claimJSON, err := json.Marshal(claim)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(claimID, claimJSON)
}

// RejectClaim rejects an insurance claim
func (s *MedTwinChaincode) RejectClaim(ctx contractapi.TransactionContextInterface,
	claimID, reviewedBy, comments string) error {
	
	claim, err := s.GetClaim(ctx, claimID)
	if err != nil {
		return err
	}

	claim.Status = "rejected"
	claim.ReviewedBy = reviewedBy
	claim.ReviewedAt = GetTxTimestamp(ctx)
	claim.Comments = comments

	claimJSON, err := json.Marshal(claim)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(claimID, claimJSON)
}

// GetClaim retrieves a claim
func (s *MedTwinChaincode) GetClaim(ctx contractapi.TransactionContextInterface, claimID string) (*InsuranceClaim, error) {
	claimJSON, err := ctx.GetStub().GetState(claimID)
	if err != nil {
		return nil, fmt.Errorf("failed to read claim: %v", err)
	}
	if claimJSON == nil {
		return nil, fmt.Errorf("claim %s does not exist", claimID)
	}

	var claim InsuranceClaim
	err = json.Unmarshal(claimJSON, &claim)
	if err != nil {
		return nil, err
	}

	return &claim, nil
}

// QueryClaimsByPatient retrieves all claims for a patient
func (s *MedTwinChaincode) QueryClaimsByPatient(ctx contractapi.TransactionContextInterface, patientID string) ([]*InsuranceClaim, error) {
	queryString := fmt.Sprintf(`{"selector":{"docType":"insuranceclaim","patientID":"%s"}}`, patientID)
	return s.getQueryResultForClaims(ctx, queryString)
}

// ============ HELPER FUNCTIONS ============

// PatientExists checks if patient exists
func (s *MedTwinChaincode) PatientExists(ctx contractapi.TransactionContextInterface, patientID string) (bool, error) {
	patientJSON, err := ctx.GetStub().GetState(patientID)
	if err != nil {
		return false, fmt.Errorf("failed to read from world state: %v", err)
	}
	return patientJSON != nil, nil
}

// RecordExists checks if record exists
func (s *MedTwinChaincode) RecordExists(ctx contractapi.TransactionContextInterface, recordID string) (bool, error) {
	recordJSON, err := ctx.GetStub().GetState(recordID)
	if err != nil {
		return false, fmt.Errorf("failed to read from world state: %v", err)
	}
	return recordJSON != nil, nil
}

// TwinExists checks if twin exists
func (s *MedTwinChaincode) TwinExists(ctx contractapi.TransactionContextInterface, twinID string) (bool, error) {
	twinJSON, err := ctx.GetStub().GetState(twinID)
	if err != nil {
		return false, fmt.Errorf("failed to read from world state: %v", err)
	}
	return twinJSON != nil, nil
}

// ClaimExists checks if claim exists
func (s *MedTwinChaincode) ClaimExists(ctx contractapi.TransactionContextInterface, claimID string) (bool, error) {
	claimJSON, err := ctx.GetStub().GetState(claimID)
	if err != nil {
		return false, fmt.Errorf("failed to read from world state: %v", err)
	}
	return claimJSON != nil, nil
}

// logAccess logs access to data
func (s *MedTwinChaincode) logAccess(ctx contractapi.TransactionContextInterface, resourceID string) error {
	clientID, err := ctx.GetClientIdentity().GetID()
	if err != nil {
		return err
	}

	access := Access{
		AccessedBy: clientID,
		AccessedAt: GetTxTimestamp(ctx),
		Purpose:    "read",
	}

	// In production, append to access log
	_ = access
	return nil
}

// getQueryResultForRecords executes query and returns records
func (s *MedTwinChaincode) getQueryResultForRecords(ctx contractapi.TransactionContextInterface, queryString string) ([]*MedicalRecord, error) {
	resultsIterator, err := ctx.GetStub().GetQueryResult(queryString)
	if err != nil {
		return nil, err
	}
	defer resultsIterator.Close()

	var records []*MedicalRecord
	for resultsIterator.HasNext() {
		queryResponse, err := resultsIterator.Next()
		if err != nil {
			return nil, err
		}

		var record MedicalRecord
		err = json.Unmarshal(queryResponse.Value, &record)
		if err != nil {
			return nil, err
		}
		records = append(records, &record)
	}

	return records, nil
}

// getQueryResultForClaims executes query and returns claims
func (s *MedTwinChaincode) getQueryResultForClaims(ctx contractapi.TransactionContextInterface, queryString string) ([]*InsuranceClaim, error) {
	resultsIterator, err := ctx.GetStub().GetQueryResult(queryString)
	if err != nil {
		return nil, err
	}
	defer resultsIterator.Close()

	var claims []*InsuranceClaim
	for resultsIterator.HasNext() {
		queryResponse, err := resultsIterator.Next()
		if err != nil {
			return nil, err
		}

		var claim InsuranceClaim
		err = json.Unmarshal(queryResponse.Value, &claim)
		if err != nil {
			return nil, err
		}
		claims = append(claims, &claim)
	}

	return claims, nil
}

func main() {
	chaincode, err := contractapi.NewChaincode(&MedTwinChaincode{})
	if err != nil {
		fmt.Printf("Error creating MedTwin chaincode: %v\n", err)
		return
	}

	if err := chaincode.Start(); err != nil {
		fmt.Printf("Error starting MedTwin chaincode: %v\n", err)
	}
}