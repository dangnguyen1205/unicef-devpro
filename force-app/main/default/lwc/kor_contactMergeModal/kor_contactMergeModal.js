/**
 * @description : show potential duplicate records of Contact
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-02-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { api, wire } from 'lwc';
import LightningModal from 'lightning/modal';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecords } from 'lightning/uiRecordApi';

// schema
import CONTACT_OBJECT from '@salesforce/schema/Contact';
import RecordTypeId from '@salesforce/schema/Contact.RecordTypeId';
import sescore__Supporter_Id__c from '@salesforce/schema/Contact.sescore__Supporter_Id__c';
import LastName from '@salesforce/schema/Contact.LastName';
import AccountId from '@salesforce/schema/Contact.AccountId';
import Account from '@salesforce/schema/Contact.Account.Name';
import KOR_Donor_Type__c from '@salesforce/schema/Contact.KOR_Donor_Type__c';
import KOR_ResidentRegistrationNumber_Encrypted__c from '@salesforce/schema/Contact.KOR_ResidentRegistrationNumber_Encrypted__c';
import Birthdate from '@salesforce/schema/Contact.Birthdate';
import KOR_RRN_Verification_Status__c from '@salesforce/schema/Contact.KOR_RRN_Verification_Status__c';
import KOR_RRN_Verification_Message__c from '@salesforce/schema/Contact.KOR_RRN_Verification_Message__c';
import KOR_Validation_Status__c from '@salesforce/schema/Contact.KOR_Validation_Status__c';
import KOR_Validation_Message__c from '@salesforce/schema/Contact.KOR_Validation_Message__c';
import KOR_Complaint_Grade__c from '@salesforce/schema/Contact.KOR_Complaint_Grade__c';
import KOR_Assigned_Agent__c from '@salesforce/schema/Contact.KOR_Assigned_Agent__c';
import KOR_Web_Id__c from '@salesforce/schema/Contact.KOR_Web_Id__c';
import KOR_Business_Number__c from '@salesforce/schema/Contact.KOR_Business_Number__c';
import KOR_Corporate_Number__c from '@salesforce/schema/Contact.KOR_Corporate_Number__c';
import sescore__Is_Child__c from '@salesforce/schema/Contact.sescore__Is_Child__c';
import sescore__Gender__c from '@salesforce/schema/Contact.sescore__Gender__c';
import Description from '@salesforce/schema/Contact.Description';
import MobilePhone from '@salesforce/schema/Contact.MobilePhone';
import Email from '@salesforce/schema/Contact.Email';
import npe01__WorkPhone__c from '@salesforce/schema/Contact.npe01__WorkPhone__c';
import HomePhone from '@salesforce/schema/Contact.HomePhone';
import Fax from '@salesforce/schema/Contact.Fax';
import KOR_Zip_Code__c from '@salesforce/schema/Contact.KOR_Zip_Code__c';
import KOR_Address__c from '@salesforce/schema/Contact.KOR_Address__c';
import KOR_Detail_Address__c from '@salesforce/schema/Contact.KOR_Detail_Address__c';
import KOR_Delivery_Area_Code__c from '@salesforce/schema/Contact.KOR_Delivery_Area_Code__c';
import sescore__Rollup_Summary__c from '@salesforce/schema/Contact.sescore__Rollup_Summary__c';
import sescore__Rollup_Summary__r from '@salesforce/schema/Contact.sescore__Rollup_Summary__r.Name';
import sescore__Campaign__c from '@salesforce/schema/Contact.sescore__Campaign__c';
import sescore__Campaign__r from '@salesforce/schema/Contact.sescore__Campaign__r.Name';
import sescore__Source_Channel__c from '@salesforce/schema/Contact.sescore__Source_Channel__c';
import sescore__Sub_Source_Channel__c from '@salesforce/schema/Contact.sescore__Sub_Source_Channel__c';
import KOR_Mindset_Group__c from '@salesforce/schema/Contact.KOR_Mindset_Group__c';
import KOR_Mindset_Detail__c from '@salesforce/schema/Contact.KOR_Mindset_Detail__c';
import sescore__Marital_Status__c from '@salesforce/schema/Contact.sescore__Marital_Status__c';
import sescore__Anonymous_Donor__c from '@salesforce/schema/Contact.sescore__Anonymous_Donor__c';
import sescore__Vulnerable_Person__c from '@salesforce/schema/Contact.sescore__Vulnerable_Person__c';
import npsp__Deceased__c from '@salesforce/schema/Contact.npsp__Deceased__c';
import KOR_Celebrity__c from '@salesforce/schema/Contact.KOR_Celebrity__c';
import sescore__Professional_Title__c from '@salesforce/schema/Contact.sescore__Professional_Title__c';
import KOR_International_Council_Sponsor__c from '@salesforce/schema/Contact.KOR_International_Council_Sponsor__c';
import KOR_Honors_Club__c from '@salesforce/schema/Contact.KOR_Honors_Club__c';
import KOR_Other_Philanthropy__c from '@salesforce/schema/Contact.KOR_Other_Philanthropy__c';
import KOR_Mid_Level_Donor__c from '@salesforce/schema/Contact.KOR_Mid_Level_Donor__c';
import KOR_Potential_Major_Donor__c from '@salesforce/schema/Contact.KOR_Potential_Major_Donor__c';
import KOR_Corporate__c from '@salesforce/schema/Contact.KOR_Corporate__c';
import KOR_Corporate_CFG__c from '@salesforce/schema/Contact.KOR_Corporate_CFG__c';
import KOR_Corporate_MBO__c from '@salesforce/schema/Contact.KOR_Corporate_MBO__c';
import KOR_Corporate_FBO__c from '@salesforce/schema/Contact.KOR_Corporate_FBO__c';
import KOR_Email_Consent__c from '@salesforce/schema/Contact.KOR_Email_Consent__c';
import sescore__Mail_Consent__c from '@salesforce/schema/Contact.sescore__Mail_Consent__c';
import sescore__Phone_Consent__c from '@salesforce/schema/Contact.sescore__Phone_Consent__c';
import KOR_TM_Happy_Call_Consent__c from '@salesforce/schema/Contact.KOR_TM_Happy_Call_Consent__c';
import KOR_Appreciation_Certificate_Plaque__c from '@salesforce/schema/Contact.KOR_Appreciation_Certificate_Plaque__c';
import KOR_Year_End_Calendar__c from '@salesforce/schema/Contact.KOR_Year_End_Calendar__c';
import KOR_Year_End_Additional_Giro__c from '@salesforce/schema/Contact.KOR_Year_End_Additional_Giro__c';
import KOR_Receipt_via_Mail__c from '@salesforce/schema/Contact.KOR_Receipt_via_Mail__c';
import KOR_Request_for_Additional_Donation__c from '@salesforce/schema/Contact.KOR_Request_for_Additional_Donation__c';
import KOR_ENews_Consent__c from '@salesforce/schema/Contact.KOR_ENews_Consent__c';
import KOR_Mailing_Zip_Code__c from '@salesforce/schema/Contact.KOR_Mailing_Zip_Code__c';
import KOR_Mailing_Address__c from '@salesforce/schema/Contact.KOR_Mailing_Address__c';
import KOR_Mailing_Address_Detail__c from '@salesforce/schema/Contact.KOR_Mailing_Address_Detail__c';
import KOR_Certificate_Request_DM__c from '@salesforce/schema/Contact.KOR_Certificate_Request_DM__c';
import KOR_Certificate_Request_Email__c from '@salesforce/schema/Contact.KOR_Certificate_Request_Email__c';
import KOR_Certificate_Request_Fax__c from '@salesforce/schema/Contact.KOR_Certificate_Request_Fax__c';
import KOR_Certificate_Request_Fast_DM__c from '@salesforce/schema/Contact.KOR_Certificate_Request_Fast_DM__c';
import KOR_Relationship_With_Myself__c from '@salesforce/schema/Contact.KOR_Relationship_With_Myself__c';
import AssistantName from '@salesforce/schema/Contact.AssistantName';
import AssistantPhone from '@salesforce/schema/Contact.AssistantPhone';
import KOR_Honors_Club_No__c from '@salesforce/schema/Contact.KOR_Honors_Club_No__c';
import KOR_Honors_Club_Join_Date__c from '@salesforce/schema/Contact.KOR_Honors_Club_Join_Date__c';
import KOR_Honors_Club_Type__c from '@salesforce/schema/Contact.KOR_Honors_Club_Type__c';
import sescore__Contact_Stage__c from '@salesforce/schema/Contact.sescore__Contact_Stage__c';
import KOR_Occupation__c from '@salesforce/schema/Contact.KOR_Occupation__c';
import KOR_Other_Occupations__c from '@salesforce/schema/Contact.KOR_Other_Occupations__c';
import KOR_Major_Gift_Potential__c from '@salesforce/schema/Contact.KOR_Major_Gift_Potential__c';
import KOR_Asset_Grade__c from '@salesforce/schema/Contact.KOR_Asset_Grade__c';
import KOR_Accessibility__c from '@salesforce/schema/Contact.KOR_Accessibility__c';
import KOR_Committed_Fund__c from '@salesforce/schema/Contact.KOR_Committed_Fund__c';
import KOR_Memo__c from '@salesforce/schema/Contact.KOR_Memo__c';
import KOR_International_Council_Join_Date__c from '@salesforce/schema/Contact.KOR_International_Council_Join_Date__c';
import KOR_International_Council_Type__c from '@salesforce/schema/Contact.KOR_International_Council_Type__c';
import KOR_Ultra_High_Sponsorship_Occupation__c from '@salesforce/schema/Contact.KOR_Ultra_High_Sponsorship_Occupation__c';
import KOR_Ultra_High_Sponsorship_Stage__c from '@salesforce/schema/Contact.KOR_Ultra_High_Sponsorship_Stage__c';
import sescore__Biography__c from '@salesforce/schema/Contact.sescore__Biography__c';
import KOR_Spouse__c from '@salesforce/schema/Contact.KOR_Spouse__c';
import KOR_Number_Of_Children__c from '@salesforce/schema/Contact.KOR_Number_Of_Children__c';
import KOR_In_Memory_Details__c from '@salesforce/schema/Contact.KOR_In_Memory_Details__c';
import sescore__Handraiser_Stage__c from '@salesforce/schema/Contact.sescore__Handraiser_Stage__c';
import sescore__Considerer_Date__c from '@salesforce/schema/Contact.sescore__Considerer_Date__c';
import KOR_Consideration_Stage__c from '@salesforce/schema/Contact.KOR_Consideration_Stage__c';
import KOR_Consideration_Pledge_Method__c from '@salesforce/schema/Contact.KOR_Consideration_Pledge_Method__c';
import KOR_Acquisition_Channel__c from '@salesforce/schema/Contact.KOR_Acquisition_Channel__c';
import KOR_Cosideration_Donation_Assets__c from '@salesforce/schema/Contact.KOR_Cosideration_Donation_Assets__c';
import KOR_Consideration_Details__c from '@salesforce/schema/Contact.KOR_Consideration_Details__c';
import sescore__Committer_Date__c from '@salesforce/schema/Contact.sescore__Committer_Date__c';
import KOR_Commitment_Pledge_Method__c from '@salesforce/schema/Contact.KOR_Commitment_Pledge_Method__c';
import KOR_Commitment_Donation_Assets__c from '@salesforce/schema/Contact.KOR_Commitment_Donation_Assets__c';
import KOR_Commitment_Details__c from '@salesforce/schema/Contact.KOR_Commitment_Details__c';
import sescore__Completer_Date__c from '@salesforce/schema/Contact.sescore__Completer_Date__c';
import KOR_Pledge_Method__c from '@salesforce/schema/Contact.KOR_Pledge_Method__c';
import KOR_Completion_Details__c from '@salesforce/schema/Contact.KOR_Completion_Details__c';
import KOR_Notarized_Office__c from '@salesforce/schema/Contact.KOR_Notarized_Office__c';
import KOR_Notary_Office_Phone__c from '@salesforce/schema/Contact.KOR_Notary_Office_Phone__c';
import KOR_Executor_Name__c from '@salesforce/schema/Contact.KOR_Executor_Name__c';
import KOR_Executor_Phone__c from '@salesforce/schema/Contact.KOR_Executor_Phone__c';
import KOR_Pledge_Amount__c from '@salesforce/schema/Contact.KOR_Pledge_Amount__c';
import KOR_Relationship_To_Donor__c from '@salesforce/schema/Contact.KOR_Relationship_To_Donor__c';
import KOR_Notarization_Cash__c from '@salesforce/schema/Contact.KOR_Notarization_Cash__c';
import KOR_Notarization_Realty__c from '@salesforce/schema/Contact.KOR_Notarization_Realty__c';
import KOR_Notarization_Stoks__c from '@salesforce/schema/Contact.KOR_Notarization_Stoks__c';
import KOR_Notarization_Other__c from '@salesforce/schema/Contact.KOR_Notarization_Other__c';
import KOR_Notarization_Details__c from '@salesforce/schema/Contact.KOR_Notarization_Details__c';
import KOR_Insurance_Company_Name__c from '@salesforce/schema/Contact.KOR_Insurance_Company_Name__c';
import KOR_Insurance_Branch_Name__c from '@salesforce/schema/Contact.KOR_Insurance_Branch_Name__c';
import KOR_Insurance_Agent_Name__c from '@salesforce/schema/Contact.KOR_Insurance_Agent_Name__c';
import KOR_Insurance_Agent_Phone__c from '@salesforce/schema/Contact.KOR_Insurance_Agent_Phone__c';
import KOR_Insurance_Policy_Number__c from '@salesforce/schema/Contact.KOR_Insurance_Policy_Number__c';
import KOR_Insurance_Pledge_Amount__c from '@salesforce/schema/Contact.KOR_Insurance_Pledge_Amount__c';
import KOR_Insurance_Details__c from '@salesforce/schema/Contact.KOR_Insurance_Details__c';
import KOR_Trust_Company_Name__c from '@salesforce/schema/Contact.KOR_Trust_Company_Name__c';
import KOR_Trust_Branch_Name__c from '@salesforce/schema/Contact.KOR_Trust_Branch_Name__c';
import KOR_Trust_Agent_Name__c from '@salesforce/schema/Contact.KOR_Trust_Agent_Name__c';
import KOR_Trust_Agent_Phone__c from '@salesforce/schema/Contact.KOR_Trust_Agent_Phone__c';
import KOR_Trust_Asset_Size__c from '@salesforce/schema/Contact.KOR_Trust_Asset_Size__c';
import KOR_Trust_Cash__c from '@salesforce/schema/Contact.KOR_Trust_Cash__c';
import KOR_Trust_Realty__c from '@salesforce/schema/Contact.KOR_Trust_Realty__c';
import KOR_Trust_Stoks__c from '@salesforce/schema/Contact.KOR_Trust_Stoks__c';
import KOR_Trust_Other__c from '@salesforce/schema/Contact.KOR_Trust_Other__c';
import KOR_Trust_Details__c from '@salesforce/schema/Contact.KOR_Trust_Details__c';
import KOR_Death_Date__c from '@salesforce/schema/Contact.KOR_Death_Date__c';
import KOR_Gift_Details__c from '@salesforce/schema/Contact.KOR_Gift_Details__c';
import sescore__Marketing_Cloud_Should_Sync__c from '@salesforce/schema/Contact.sescore__Marketing_Cloud_Should_Sync__c';
import sescore__Hard_Bounce__c from '@salesforce/schema/Contact.sescore__Hard_Bounce__c';
import sescore__Hard_Bounced_Date__c from '@salesforce/schema/Contact.sescore__Hard_Bounced_Date__c';
import sescore__Hard_Bounced_Email__c from '@salesforce/schema/Contact.sescore__Hard_Bounced_Email__c';
import sescore__MC_Last_Click_Date__c from '@salesforce/schema/Contact.sescore__MC_Last_Click_Date__c';
import sescore__MC_Last_Email_Open_Date__c from '@salesforce/schema/Contact.sescore__MC_Last_Email_Open_Date__c';
import sescore__MC_Last_Email_Sent_Date__c from '@salesforce/schema/Contact.sescore__MC_Last_Email_Sent_Date__c';
import OwnerId from '@salesforce/schema/Contact.OwnerId';
import CreatedById from '@salesforce/schema/Contact.CreatedById';
import LastModifiedById from '@salesforce/schema/Contact.LastModifiedById';
import IndividualId from '@salesforce/schema/Contact.IndividualId';
import sescore__Country__c from '@salesforce/schema/Contact.sescore__Country__c';
import sescore__Fundraiser_Id__c from '@salesforce/schema/Contact.sescore__Fundraiser_Id__c';
import sescore__Fundraiser_Level__c from '@salesforce/schema/Contact.sescore__Fundraiser_Level__c';
import sescore__Fundraiser_Active__c from '@salesforce/schema/Contact.sescore__Fundraiser_Active__c';
import sescore__Nickname__c from '@salesforce/schema/Contact.sescore__Nickname__c';
import Department from '@salesforce/schema/Contact.Department';
import Title from '@salesforce/schema/Contact.Title';
import KOR_Is_Primary__c from '@salesforce/schema/Contact.KOR_Is_Primary__c';
import KOR_Flag__c from '@salesforce/schema/Contact.KOR_Flag__c';
import KOR_Total_Amount_Of_Donation__c from '@salesforce/schema/Contact.KOR_Total_Amount_Of_Donation__c';
import KOR_Current_Year_One_Off_Donation_Amount__c from '@salesforce/schema/Contact.KOR_Current_Year_One_Off_Donation_Amount__c';
import Bypass_Validation__c from '@salesforce/schema/Contact.Bypass_Validation__c';
import KOR_One_Off_Donation_Count__c from '@salesforce/schema/Contact.KOR_One_Off_Donation_Count__c';
import KOR_External_User_Sharing__c from '@salesforce/schema/Contact.KOR_External_User_Sharing__c';
import KOR_Bypass_Validation__c from '@salesforce/schema/Contact.KOR_Bypass_Validation__c';
import KOR_First_Recurring_Donation__c from '@salesforce/schema/Contact.KOR_First_Recurring_Donation__c';
import et4ae5__HasOptedOutOfMobile__c from '@salesforce/schema/Contact.et4ae5__HasOptedOutOfMobile__c';
import et4ae5__Mobile_Country_Code__c from '@salesforce/schema/Contact.et4ae5__Mobile_Country_Code__c';
import KOR_Has_Identity_Number__c from '@salesforce/schema/Contact.KOR_Has_Identity_Number__c';
import KOR_Department__c from '@salesforce/schema/Contact.KOR_Department__c';
import KOR_Mig_Created_By__c from '@salesforce/schema/Contact.KOR_Mig_Created_By__c';
import KOR_Mig_Created_Date__c from '@salesforce/schema/Contact.KOR_Mig_Created_Date__c';
import KOR_Mig_Datasource__c from '@salesforce/schema/Contact.KOR_Mig_Datasource__c';
import KOR_Mig_Date__c from '@salesforce/schema/Contact.KOR_Mig_Date__c';
import KOR_Mig_Modified_By__c from '@salesforce/schema/Contact.KOR_Mig_Modified_By__c';
import KOR_Mig_Modified_Date__c from '@salesforce/schema/Contact.KOR_Mig_Modified_Date__c';
import KOR_Mig_Sn__c from '@salesforce/schema/Contact.KOR_Mig_Sn__c';
import KOR_Web_Signup_DT__c from '@salesforce/schema/Contact.KOR_Web_Signup_DT__c';
import KOR_Withdraw_Opinion__c from '@salesforce/schema/Contact.KOR_Withdraw_Opinion__c';
import KOR_Withdraw_Reason__c from '@salesforce/schema/Contact.KOR_Withdraw_Reason__c';
import KOR_Ru_Pledge_Amount__c from '@salesforce/schema/Contact.KOR_Ru_Pledge_Amount__c';
import KOR_Active_Pledge_Count__c from '@salesforce/schema/Contact.KOR_Active_Pledge_Count__c';
import KOR_Control_Group__c from '@salesforce/schema/Contact.KOR_Control_Group__c';
import KOR_Last_Virtual_Account_Number__c from '@salesforce/schema/Contact.KOR_Last_Virtual_Account_Number__c';
import KOR_Last_Donation_Amount__c from '@salesforce/schema/Contact.KOR_Last_Donation_Amount__c';
import KOR_Last_Donation_Date__c from '@salesforce/schema/Contact.KOR_Last_Donation_Date__c';
import KOR_Last_Donation_Id__c from '@salesforce/schema/Contact.KOR_Last_Donation_Id__c';
import HasOptedOutOfEmail from '@salesforce/schema/Contact.HasOptedOutOfEmail';
import KOR_Storage_Expiration_Date__c from '@salesforce/schema/Contact.KOR_Storage_Expiration_Date__c';

// helper
import { getErrorMessage, dispatchToast } from './helper/toast.js';
// dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky
import { format } from "./helper/string.js";

// apex
import mergeContacts from "@salesforce/apex/KOR_ContactPotentialDuplicatesCtrl.mergeContacts";

// schema
import RESIDENT_REGISTRATION_NUMBER_FIELD from "@salesforce/schema/Contact.KOR_ResidentRegistrationNumber_Encrypted__c";

// const
const PRINCIPAL = 'principal';

const CONTACT_COLUMNS = [
    {
        label: 'Name',
        fieldName: 'Name',
    },
    {
        label: 'sescore__Supporter_Id__c',
        fieldName: 'sescore__Supporter_Id__c',
    },
    {
        label: 'KOR_Donor_Type__c',
        fieldName: 'KOR_Donor_Type__c',
    },
    {
        label: 'KOR_ResidentRegistrationNumber_Encrypted__c',
        fieldName: 'KOR_ResidentRegistrationNumber_Encrypted__c',
    },
    {
        label: 'Birthdate',
        fieldName: 'Birthdate',
        type: 'date'
    },
    {
        label: 'MobilePhone',
        fieldName: 'MobilePhone',
        type: 'phone'
    },
    {
        label: 'Email',
        fieldName: 'Email',
        type: 'email'
    },
    {
        label: 'KOR_Web_Id__c',
        fieldName: 'KOR_Web_Id__c',
        type: 'text'
    },
    {
        label: 'CreatedDate',
        fieldName: 'CreatedDate',
        type: 'date'
    },
];

const COMPARED_COLUMNS = [
    PRINCIPAL,
    'RecordTypeId',
    'sescore__Supporter_Id__c',
    'LastName',
    'KOR_Donor_Type__c',
    'KOR_ResidentRegistrationNumber_Encrypted__c',
    'Birthdate',
    'KOR_RRN_Verification_Status__c',
    'KOR_RRN_Verification_Message__c',
    'KOR_Validation_Status__c',
    'KOR_Validation_Message__c',
    'KOR_Complaint_Grade__c',
    'KOR_Assigned_Agent__c',
    'KOR_Web_Id__c',
    'KOR_Business_Number__c',
    'KOR_Corporate_Number__c',
    'sescore__Is_Child__c',
    'sescore__Gender__c',
    'Description',
    'MobilePhone',
    'Email',
    'npe01__WorkPhone__c',
    'HomePhone',
    'Fax',
    'KOR_Zip_Code__c',
    'KOR_Address__c',
    'KOR_Detail_Address__c',
    'KOR_Delivery_Area_Code__c',
    'sescore__Rollup_Summary__c',
    'sescore__Campaign__c',
    'sescore__Source_Channel__c',
    'sescore__Sub_Source_Channel__c',
    'KOR_Mindset_Group__c',
    'KOR_Mindset_Detail__c',
    'sescore__Marital_Status__c',
    'sescore__Anonymous_Donor__c',
    'sescore__Vulnerable_Person__c',
    'npsp__Deceased__c',
    'KOR_Celebrity__c',
    'sescore__Professional_Title__c',
    'KOR_International_Council_Sponsor__c',
    'KOR_Honors_Club__c',
    'KOR_Other_Philanthropy__c',
    'KOR_Mid_Level_Donor__c',
    'KOR_Potential_Major_Donor__c',
    'KOR_Corporate__c',
    'KOR_Corporate_CFG__c',
    'KOR_Corporate_MBO__c',
    'KOR_Corporate_FBO__c',
    'sescore__Phone_Consent__c',
    'KOR_Email_Consent__c',
    'sescore__Mail_Consent__c',
    'HasOptedOutOfEmail',
    'KOR_TM_Happy_Call_Consent__c',
    'KOR_Appreciation_Certificate_Plaque__c',
    'KOR_Year_End_Calendar__c',
    'KOR_Year_End_Additional_Giro__c',
    'KOR_Receipt_via_Mail__c',
    'KOR_Request_for_Additional_Donation__c',
    'KOR_ENews_Consent__c',
    'KOR_Mailing_Zip_Code__c',
    'KOR_Mailing_Address__c',
    'KOR_Mailing_Address_Detail__c',
    'KOR_Certificate_Request_DM__c',
    'KOR_Certificate_Request_Email__c',
    'KOR_Certificate_Request_Fax__c',
    'KOR_Certificate_Request_Fast_DM__c',
    'KOR_Relationship_With_Myself__c',
    'AssistantName',
    'AssistantPhone',
    'KOR_Honors_Club_No__c',
    'KOR_Honors_Club_Join_Date__c',
    'KOR_Honors_Club_Type__c',
    'sescore__Contact_Stage__c',
    'KOR_Occupation__c',
    'KOR_Other_Occupations__c',
    'KOR_Major_Gift_Potential__c',
    'KOR_Asset_Grade__c',
    'KOR_Accessibility__c',
    'KOR_Committed_Fund__c',
    'KOR_Memo__c',
    'KOR_International_Council_Join_Date__c',
    'KOR_International_Council_Type__c',
    'KOR_Ultra_High_Sponsorship_Occupation__c',
    'KOR_Ultra_High_Sponsorship_Stage__c',
    'sescore__Biography__c',
    'KOR_Spouse__c',
    'KOR_Number_Of_Children__c',
    'KOR_In_Memory_Details__c',
    'sescore__Handraiser_Stage__c',
    'sescore__Considerer_Date__c',
    'KOR_Consideration_Stage__c',
    'KOR_Consideration_Pledge_Method__c',
    'KOR_Acquisition_Channel__c',
    'KOR_Cosideration_Donation_Assets__c',
    'KOR_Consideration_Details__c',
    'sescore__Committer_Date__c',
    'KOR_Commitment_Pledge_Method__c',
    'KOR_Commitment_Donation_Assets__c',
    'KOR_Commitment_Details__c',
    'sescore__Completer_Date__c',
    'KOR_Pledge_Method__c',
    'KOR_Completion_Details__c',
    'KOR_Notarized_Office__c',
    'KOR_Notary_Office_Phone__c',
    'KOR_Executor_Name__c',
    'KOR_Executor_Phone__c',
    'KOR_Pledge_Amount__c',
    'KOR_Relationship_To_Donor__c',
    'KOR_Notarization_Cash__c',
    'KOR_Notarization_Realty__c',
    'KOR_Notarization_Stoks__c',
    'KOR_Notarization_Other__c',
    'KOR_Notarization_Details__c',
    'KOR_Insurance_Company_Name__c',
    'KOR_Insurance_Branch_Name__c',
    'KOR_Insurance_Agent_Name__c',
    'KOR_Insurance_Agent_Phone__c',
    'KOR_Insurance_Policy_Number__c',
    'KOR_Insurance_Pledge_Amount__c',
    'KOR_Insurance_Details__c',
    'KOR_Trust_Company_Name__c',
    'KOR_Trust_Branch_Name__c',
    'KOR_Trust_Agent_Name__c',
    'KOR_Trust_Agent_Phone__c',
    'KOR_Trust_Asset_Size__c',
    'KOR_Trust_Cash__c',
    'KOR_Trust_Realty__c',
    'KOR_Trust_Stoks__c',
    'KOR_Trust_Other__c',
    'KOR_Trust_Details__c',
    'KOR_Death_Date__c',
    'KOR_Gift_Details__c',
    'sescore__Marketing_Cloud_Should_Sync__c',
    'sescore__Hard_Bounce__c',
    'sescore__Hard_Bounced_Date__c',
    'sescore__Hard_Bounced_Email__c',
    'sescore__MC_Last_Click_Date__c',
    'sescore__MC_Last_Email_Open_Date__c',
    'sescore__MC_Last_Email_Sent_Date__c',
    'OwnerId',
    'CreatedById',
    'LastModifiedById',
    'IndividualId',
    'sescore__Country__c',
    'sescore__Fundraiser_Id__c',
    'sescore__Fundraiser_Level__c',
    'sescore__Fundraiser_Active__c',
    'sescore__Nickname__c',
    'Department',
    'Title',
    'KOR_Is_Primary__c',
    'KOR_Flag__c',
    'KOR_Total_Amount_Of_Donation__c',
    'KOR_Current_Year_One_Off_Donation_Amount__c',
    'Bypass_Validation__c',
    'KOR_One_Off_Donation_Count__c',
    'KOR_External_User_Sharing__c',
    'KOR_Bypass_Validation__c',
    'KOR_First_Recurring_Donation__c',
    'et4ae5__HasOptedOutOfMobile__c',
    'et4ae5__Mobile_Country_Code__c',
    'KOR_Has_Identity_Number__c',
    'KOR_Department__c',
    'KOR_Mig_Created_By__c',
    'KOR_Mig_Created_Date__c',
    'KOR_Mig_Datasource__c',
    'KOR_Mig_Date__c',
    'KOR_Mig_Modified_By__c',
    'KOR_Mig_Modified_Date__c',
    'KOR_Mig_Sn__c',
    'KOR_Web_Signup_DT__c',
    'KOR_Withdraw_Opinion__c',
    'KOR_Withdraw_Reason__c',
    'KOR_Ru_Pledge_Amount__c',
    'KOR_Active_Pledge_Count__c',
    'KOR_Control_Group__c',
    'KOR_Last_Virtual_Account_Number__c',
    'KOR_Last_Donation_Amount__c',
    'KOR_Last_Donation_Date__c',
    'KOR_Last_Donation_Id__c',
    'KOR_Storage_Expiration_Date__c',
]

const COMPARED_COLUMNS_WIRE = [
    'Contact.RecordTypeId',
    'Contact.RecordType.Name',
    'Contact.sescore__Supporter_Id__c',
    'Contact.LastName',
    'Contact.KOR_Donor_Type__c',
    'Contact.KOR_ResidentRegistrationNumber_Encrypted__c',
    'Contact.Birthdate',
    'Contact.KOR_RRN_Verification_Status__c',
    'Contact.KOR_RRN_Verification_Message__c',
    'Contact.KOR_Validation_Status__c',
    'Contact.KOR_Validation_Message__c',
    'Contact.KOR_Complaint_Grade__c',
    'Contact.KOR_Assigned_Agent__c',
    'Contact.KOR_Assigned_Agent__r.Name',
    'Contact.KOR_Web_Id__c',
    'Contact.KOR_Business_Number__c',
    'Contact.KOR_Corporate_Number__c',
    'Contact.sescore__Is_Child__c',
    'Contact.sescore__Gender__c',
    'Contact.Description',
    'Contact.MobilePhone',
    'Contact.Email',
    'Contact.npe01__WorkPhone__c',
    'Contact.HomePhone',
    'Contact.Fax',
    'Contact.KOR_Zip_Code__c',
    'Contact.KOR_Address__c',
    'Contact.KOR_Detail_Address__c',
    'Contact.KOR_Delivery_Area_Code__c',
    'Contact.sescore__Rollup_Summary__c',
    'Contact.sescore__Rollup_Summary__r.Name',
    'Contact.sescore__Campaign__c',
    'Contact.sescore__Campaign__r.Name',
    'Contact.sescore__Source_Channel__c',
    'Contact.sescore__Sub_Source_Channel__c',
    'Contact.KOR_Mindset_Group__c',
    'Contact.KOR_Mindset_Detail__c',
    'Contact.sescore__Marital_Status__c',
    'Contact.sescore__Anonymous_Donor__c',
    'Contact.sescore__Vulnerable_Person__c',
    'Contact.npsp__Deceased__c',
    'Contact.KOR_Celebrity__c',
    'Contact.sescore__Professional_Title__c',
    'Contact.KOR_International_Council_Sponsor__c',
    'Contact.KOR_Honors_Club__c',
    'Contact.KOR_Other_Philanthropy__c',
    'Contact.KOR_Mid_Level_Donor__c',
    'Contact.KOR_Potential_Major_Donor__c',
    'Contact.KOR_Corporate__c',
    'Contact.KOR_Corporate_CFG__c',
    'Contact.KOR_Corporate_MBO__c',
    'Contact.KOR_Corporate_FBO__c',
    'Contact.sescore__Phone_Consent__c',
    'Contact.KOR_Email_Consent__c',
    'Contact.sescore__Mail_Consent__c',
    'Contact.HasOptedOutOfEmail',
    'Contact.KOR_TM_Happy_Call_Consent__c',
    'Contact.KOR_Appreciation_Certificate_Plaque__c',
    'Contact.KOR_Year_End_Calendar__c',
    'Contact.KOR_Year_End_Additional_Giro__c',
    'Contact.KOR_Receipt_via_Mail__c',
    'Contact.KOR_Request_for_Additional_Donation__c',
    'Contact.KOR_ENews_Consent__c',
    'Contact.KOR_Mailing_Zip_Code__c',
    'Contact.KOR_Mailing_Address__c',
    'Contact.KOR_Mailing_Address_Detail__c',
    'Contact.KOR_Certificate_Request_DM__c',
    'Contact.KOR_Certificate_Request_Email__c',
    'Contact.KOR_Certificate_Request_Fax__c',
    'Contact.KOR_Certificate_Request_Fast_DM__c',
    'Contact.KOR_Relationship_With_Myself__c',
    'Contact.AssistantName',
    'Contact.AssistantPhone',
    'Contact.KOR_Honors_Club_No__c',
    'Contact.KOR_Honors_Club_Join_Date__c',
    'Contact.KOR_Honors_Club_Type__c',
    'Contact.sescore__Contact_Stage__c',
    'Contact.KOR_Occupation__c',
    'Contact.KOR_Other_Occupations__c',
    'Contact.KOR_Major_Gift_Potential__c',
    'Contact.KOR_Asset_Grade__c',
    'Contact.KOR_Accessibility__c',
    'Contact.KOR_Committed_Fund__c',
    'Contact.KOR_Memo__c',
    'Contact.KOR_International_Council_Join_Date__c',
    'Contact.KOR_International_Council_Type__c',
    'Contact.KOR_Ultra_High_Sponsorship_Occupation__c',
    'Contact.KOR_Ultra_High_Sponsorship_Stage__c',
    'Contact.sescore__Biography__c',
    'Contact.KOR_Spouse__c',
    'Contact.KOR_Number_Of_Children__c',
    'Contact.KOR_In_Memory_Details__c',
    'Contact.sescore__Handraiser_Stage__c',
    'Contact.sescore__Considerer_Date__c',
    'Contact.KOR_Consideration_Stage__c',
    'Contact.KOR_Consideration_Pledge_Method__c',
    'Contact.KOR_Acquisition_Channel__c',
    'Contact.KOR_Cosideration_Donation_Assets__c',
    'Contact.KOR_Consideration_Details__c',
    'Contact.sescore__Committer_Date__c',
    'Contact.KOR_Commitment_Pledge_Method__c',
    'Contact.KOR_Commitment_Donation_Assets__c',
    'Contact.KOR_Commitment_Details__c',
    'Contact.sescore__Completer_Date__c',
    'Contact.KOR_Pledge_Method__c',
    'Contact.KOR_Completion_Details__c',
    'Contact.KOR_Notarized_Office__c',
    'Contact.KOR_Notary_Office_Phone__c',
    'Contact.KOR_Executor_Name__c',
    'Contact.KOR_Executor_Phone__c',
    'Contact.KOR_Pledge_Amount__c',
    'Contact.KOR_Relationship_To_Donor__c',
    'Contact.KOR_Notarization_Cash__c',
    'Contact.KOR_Notarization_Realty__c',
    'Contact.KOR_Notarization_Stoks__c',
    'Contact.KOR_Notarization_Other__c',
    'Contact.KOR_Notarization_Details__c',
    'Contact.KOR_Insurance_Company_Name__c',
    'Contact.KOR_Insurance_Branch_Name__c',
    'Contact.KOR_Insurance_Agent_Name__c',
    'Contact.KOR_Insurance_Agent_Phone__c',
    'Contact.KOR_Insurance_Policy_Number__c',
    'Contact.KOR_Insurance_Pledge_Amount__c',
    'Contact.KOR_Insurance_Details__c',
    'Contact.KOR_Trust_Company_Name__c',
    'Contact.KOR_Trust_Branch_Name__c',
    'Contact.KOR_Trust_Agent_Name__c',
    'Contact.KOR_Trust_Agent_Phone__c',
    'Contact.KOR_Trust_Asset_Size__c',
    'Contact.KOR_Trust_Cash__c',
    'Contact.KOR_Trust_Realty__c',
    'Contact.KOR_Trust_Stoks__c',
    'Contact.KOR_Trust_Other__c',
    'Contact.KOR_Trust_Details__c',
    'Contact.KOR_Death_Date__c',
    'Contact.KOR_Gift_Details__c',
    'Contact.sescore__Marketing_Cloud_Should_Sync__c',
    'Contact.sescore__Hard_Bounce__c',
    'Contact.sescore__Hard_Bounced_Date__c',
    'Contact.sescore__Hard_Bounced_Email__c',
    'Contact.sescore__MC_Last_Click_Date__c',
    'Contact.sescore__MC_Last_Email_Open_Date__c',
    'Contact.sescore__MC_Last_Email_Sent_Date__c',
    'Contact.OwnerId',
    'Contact.Owner.Name',
    'Contact.CreatedById',
    'Contact.CreatedBy.Name',
    'Contact.LastModifiedById',
    'Contact.LastModifiedBy.Name',
    'Contact.IndividualId',
    'Contact.Individual.Name',
    'Contact.sescore__Country__c',
    'Contact.sescore__Fundraiser_Id__c',
    'Contact.sescore__Fundraiser_Level__c',
    'Contact.sescore__Fundraiser_Active__c',
    'Contact.sescore__Nickname__c',
    'Contact.Department',
    'Contact.Title',
    'Contact.KOR_Is_Primary__c',
    'Contact.KOR_Flag__c',
    'Contact.KOR_Total_Amount_Of_Donation__c',
    'Contact.KOR_Current_Year_One_Off_Donation_Amount__c',
    'Contact.Bypass_Validation__c',
    'Contact.KOR_One_Off_Donation_Count__c',
    'Contact.KOR_External_User_Sharing__c',
    'Contact.KOR_Bypass_Validation__c',
    'Contact.KOR_First_Recurring_Donation__c',
    'Contact.KOR_First_Recurring_Donation__r.Name',
    'Contact.et4ae5__HasOptedOutOfMobile__c',
    'Contact.et4ae5__Mobile_Country_Code__c',
    'Contact.KOR_Has_Identity_Number__c',
    'Contact.KOR_Department__c',
    'Contact.KOR_Mig_Created_By__c',
    'Contact.KOR_Mig_Created_Date__c',
    'Contact.KOR_Mig_Datasource__c',
    'Contact.KOR_Mig_Date__c',
    'Contact.KOR_Mig_Modified_By__c',
    'Contact.KOR_Mig_Modified_Date__c',
    'Contact.KOR_Mig_Sn__c',
    'Contact.KOR_Web_Signup_DT__c',
    'Contact.KOR_Withdraw_Opinion__c',
    'Contact.KOR_Withdraw_Reason__c',
    'Contact.KOR_Ru_Pledge_Amount__c',
    'Contact.KOR_Active_Pledge_Count__c',
    'Contact.KOR_Control_Group__c',
    'Contact.KOR_Last_Virtual_Account_Number__c',
    'Contact.KOR_Last_Virtual_Account_Number__r.Name',
    'Contact.KOR_Last_Donation_Amount__c',
    'Contact.KOR_Last_Donation_Date__c',
    'Contact.KOR_Last_Donation_Id__c',
    'Contact.KOR_Storage_Expiration_Date__c',
]

const COMPARED_COLUMNS_LOOKUP_FIELD = {
    'RecordType': 'RecordTypeId',
    'sescore__Rollup_Summary__r': 'sescore__Rollup_Summary__c',
    'sescore__Campaign__r': 'sescore__Campaign__c',
    'KOR_Assigned_Agent__r': 'KOR_Assigned_Agent__c',
    'KOR_First_Recurring_Donation__r': 'KOR_First_Recurring_Donation__c',
    'KOR_Last_Virtual_Account_Number__r': 'KOR_Last_Virtual_Account_Number__c',
    'Owner': 'OwnerId',
    'CreatedBy': 'CreatedById',
    'LastModifiedBy': 'LastModifiedById',
    'Individual': 'IndividualId',
};

export default class Kor_contactMergeModal extends LightningModal {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api labels;
    @api encryptedFieldMap;
    @api dupicateContacts = [];
    @api maxRowSelect = 2;
    @api selectedIds = [];
    columns = CONTACT_COLUMNS;
    comparedColumns = COMPARED_COLUMNS;
    comparedColumnsLabel = {};
    currentStep = "1";
    selectedRows = [];                  // from datatable
    selectedRowsDisplay = [];           // for displaying
    selectedRowsRawValue = [];          // hold wire result
    hasMarkDefaultSelected = true;
    priorityFields = {};
    differentFieldValueMap = {};
    showSpinner = false;
    // uniqueFields = [];

    get showBackButton() {
        return parseInt(this.currentStep) > 1;
    }

    get showNextButton() {
        return parseInt(this.currentStep) < 3;
    }

    get showMergeButton() {
        return parseInt(this.currentStep) === 3;
    }

    get disableNextButton() {
        return this.selectedRows.length < 2;
    }

    get totalCount() {
        return `${this.dupicateContacts.length} items`
    }

    get currentStepName() {
        const currentStepNumber = parseInt(this.currentStep);

        switch (currentStepNumber) {
            case 1:
                return this.labels.lbViewDuplicatesStep
            case 2:
                return this.labels.lbCompareRecordsStep
            case 3:
                return this.labels.lbConfirmMergeStep
        }
    }

    get currentStepDetail() {
        const currentStepNumber = parseInt(this.currentStep);

        switch (currentStepNumber) {
            case 1:
                return '';
            case 2:
                return this.labels.msgCompareDetail
            case 3:
                return this.labels.msgMergeDetail
        }
    }

    get msgMergeGuide() {
        return this.selectedRows.length === this.maxRowSelect ? this.msgMergeGuide2 : this.msgMergeGuide1;
    }

    get msgMergeGuide1() {
        return format(this.labels.msgMergeGuide1, this.maxRowSelect);
    }

    get msgMergeGuide2() {
        return format(this.labels.msgMergeGuide2, this.maxRowSelect);
    }

    get isViewDuplicateStep() {
        return parseInt(this.currentStep) === 1;
    }

    get isCompareRecordStep() {
        return parseInt(this.currentStep) === 2;
    }

    get isConfirmMergingStep() {
        return parseInt(this.currentStep) === 3;
    }

    get recordsConfig() {
        return [
            {
                recordIds: this.selectedIds,
                fields: COMPARED_COLUMNS_WIRE,
            },
        ];
    }

    // get contact object info
    @wire(getObjectInfo, { objectApiName: CONTACT_OBJECT })
    getContactInfo({ error, data }) {
        if (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            const translatedColumns = this.columns.map((col) => {
                return {
                    ...col,
                    label: data.fields[col.label]?.label || col.label,
                };
            });

            this.columns = translatedColumns;

            this.comparedColumnsLabel = Object.fromEntries(
                this.comparedColumns.map(key => [key, data.fields[key]?.label || key])
            );
            this.comparedColumnsLabel = Object.assign(this.comparedColumnsLabel, { [PRINCIPAL]: this.labels.lbPrincipalRecord });

            // get unique fields (unique = true)
            // this.uniqueFields = Object.keys(data.fields).filter(
            //     (fieldName) => data.fields[fieldName].unique === true
            // );
        }
    };

    // get selected records
    @wire(getRecords, { records: '$recordsConfig' })
    getSelectedRecords({ error, data }) {
        if (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data && data.results.length >= 2) {
            this.selectedRowsDisplay = [];
            this.selectedRowsRawValue = data.results.map(item => item.result);

            data.results.forEach((record) => {
                var eachRecord = { Id: record.result.id };

                // get fields' display value
                this.comparedColumns.forEach((col) => {
                    var value;

                    // assign encrypted field
                    if (col === RESIDENT_REGISTRATION_NUMBER_FIELD.fieldApiName) {
                        value = this.encryptedFieldMap[record.result.id];
                    } else {
                        const displayValue  = record.result.fields[col]?.displayValue;
                        const rawValue      = record.result.fields[col]?.value;
                        value         = displayValue || rawValue;
                    }

                    eachRecord = Object.assign(eachRecord, { [col]: value });
                });

                // get relationship fields' display value
                Object.keys(COMPARED_COLUMNS_LOOKUP_FIELD).forEach((col) => {
                    const value = record.result.fields[col]?.displayValue;
                    const fieldName = COMPARED_COLUMNS_LOOKUP_FIELD[col];
                    eachRecord = Object.assign(eachRecord, { [fieldName]: value });
                });

                // add default pricinpal row
                eachRecord = Object.assign(eachRecord, { [PRINCIPAL]: this.labels.lbUseAsPrincipal });
                this.selectedRowsDisplay.push(eachRecord);
            });

            // init different field-value map
            this.comparedColumns.forEach((col) => {
                var isEqualSoFar = true;

                data.results.forEach((record, index) => {
                    var priorityValue;

                    // assign encrypted field
                    if (col === RESIDENT_REGISTRATION_NUMBER_FIELD.fieldApiName) {
                        priorityValue = this.encryptedFieldMap[record.result.id];
                    } else {
                        const displayValue  = record.result.fields[col]?.displayValue;
                        const rawValue      = record.result.fields[col]?.value;
                        priorityValue       = rawValue || displayValue; // prioritize raw value
                    }

                    // first record
                    if (index === 0) {
                        this.differentFieldValueMap = Object.assign(this.differentFieldValueMap, { [col]: priorityValue });

                    // last record
                    } else if (index === data.results.length - 1 && isEqualSoFar) {
                        const previousValue = this.differentFieldValueMap[col];
                        this.differentFieldValueMap = Object.assign(this.differentFieldValueMap, { [col]: previousValue !== priorityValue });

                    // other record
                    } else if (isEqualSoFar) {
                        const previousValue = this.differentFieldValueMap[col];

                        if (priorityValue !== previousValue) {
                            this.differentFieldValueMap = Object.assign(this.differentFieldValueMap, { [col]: true });
                            isEqualSoFar = false;
                        }
                    }
                });
            });
            this.differentFieldValueMap = Object.assign(this.differentFieldValueMap, { [PRINCIPAL]: true });
        }
    };

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    async handleMerge() {
        try {
            this.showSpinner = true;
            this.disableClose = true;

            const priorityFieldsCloned = Object.assign({}, this.priorityFields);
            var contact = { Id: priorityFieldsCloned[PRINCIPAL] };
            delete priorityFieldsCloned[PRINCIPAL];

            Object.keys(priorityFieldsCloned).forEach((col) => {
                const selectedRecordId  = priorityFieldsCloned[col];
                const selectedRecord    = this.selectedRowsRawValue.find(record => record.id === selectedRecordId)
                var fieldValue;

                if (col === RESIDENT_REGISTRATION_NUMBER_FIELD.fieldApiName) {
                    fieldValue = this.encryptedFieldMap[selectedRecordId];
                } else {
                    fieldValue = selectedRecord.fields[col].value;
                }

                // save unique field values for later
                // var contactWithUniqueFieldValues = {};
                // if (this.uniqueFields.includes(col)) {
                //     contactWithUniqueFieldValues = Object.assign(contactWithUniqueFieldValues, { [col]: fieldValue });
                // } else {
                //     contact = Object.assign(contact, { [col]: fieldValue });
                // }
                contact = Object.assign(contact, { [col]: fieldValue });
            });

            const contactToMergeIdList = this.selectedIds.filter(id => id !== contact.Id);
            const contactId = await mergeContacts({
                contact: contact,
                contactToMergeIdList: contactToMergeIdList,
            });

            this.disableClose = false;  // enable modal from closing
            this.close(contactId);
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.disableClose = false;
            this.showSpinner = false;
        }
    }

    handleSelectAll(event) {
        try {
            const recordId = event.currentTarget.dataset.id;
            this.markSelected(recordId);
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    markSelected(recordId) {
        // const pricipalRadio = this.template.querySelector(`input[name="principal"][data-id="${recordId}"]`);
        // if (pricipalRadio) {
        //     pricipalRadio.checked = true;
        // }
        const fieldValueOptions = this.template.querySelectorAll(`c-kor_contact-merge-field-value-options[data-id="${recordId}"]`) || [];
        fieldValueOptions.forEach((fvo) => {
            fvo.markSelected();
        });
    }

    handleNextStep() {
        this.currentStep = `${parseInt(this.currentStep) + 1}`;
        this.hasMarkDefaultSelected = !(this.currentStep === '2');
    }

    handlePreviousStep() {
        this.currentStep = `${parseInt(this.currentStep) - 1}`;
        // clear selected when back to view duplicate screen
        this.priorityFields = this.currentStep === '1' ? {} : this.priorityFields;
    }

    handleRowSelection(event) {
        try {
            this.selectedRows = event.detail.selectedRows;
            this.selectedIds = this.selectedRows.map(row => row.Id);
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    handleFieldValueSelected(event) {
        try {
            this.priorityFields = Object.assign(this.priorityFields, event.detail);
            const fieldApiName = Object.keys(event.detail)[0];

            if (this.hasMarkDefaultSelected && ['HasOptedOutOfEmail', 'KOR_Email_Consent__c'].includes(fieldApiName)) {
                var correspondingFieldApiName;
                var correspondingRecordid = event.detail[fieldApiName];

                switch (fieldApiName) {
                    case 'HasOptedOutOfEmail':
                        correspondingFieldApiName = 'KOR_Email_Consent__c';
                        break;
                    case 'KOR_Email_Consent__c':
                        correspondingFieldApiName = 'HasOptedOutOfEmail';
                        break;
                }

                const correspondingRadio = this.template.querySelector(`c-kor_contact-merge-field-value-options[data-name="${correspondingFieldApiName}"][data-id="${correspondingRecordid}"]`);
                if (correspondingRadio) {
                    correspondingRadio.markSelectedOnly();
                }
                this.priorityFields = Object.assign(this.priorityFields, {
                    [correspondingFieldApiName]: correspondingRecordid
                });
            }

        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    renderedCallback() {
        if (!this.hasMarkDefaultSelected) {
            this.markSelected(this.selectedIds[0]);
            this.hasMarkDefaultSelected = true;
        }
    }
}