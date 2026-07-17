/*
* @description          : Register temporary donor information from Digital Signup as a new temp Pledge record 
* @author               : kdw0737@daeucna.com
* @date                 : 09-01-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/27/2025      Initial Version
*/
public with sharing class KOR_IF_F2F_001 implements KOR_IF_UserInterface {

    public KOR_IF_F2F_001() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        List<Map<String, Object>> rstList = new List<Map<String, Object>>();
        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        
        Savepoint sp = Database.setSavepoint(); // set savepoint
        
        try {
            // 1. request parameter
            Map<String, Object> datas = (Map<String, Object>) vo.get('datas');

            if(datas == null) {
                throw new KOR_IF_BIZEXCEPTION('reqeust 데이터가 없습니다.');
            }

            String donorType = KOR_IF_MetadataHelper.getString2Object(datas.get('donor_type'));
            String donorName = KOR_IF_MetadataHelper.getString2Object(datas.get('donor_name'));
            String donorRegistraionNo = KOR_IF_MetadataHelper.getString2Object(datas.get('donor_registration_no'));
            String donorBusinessRegistrationNo = KOR_IF_MetadataHelper.getString2Object(datas.get('donor_business_registration_no'));
            String gender = KOR_IF_MetadataHelper.getString2Object(datas.get('gender'));
            String homePhone = KOR_IF_MetadataHelper.getString2Object(datas.get('home_phone'));
            String mobilePhone = KOR_IF_MetadataHelper.getString2Object(datas.get('mobile_phone'));
            String email = KOR_IF_MetadataHelper.getString2Object(datas.get('email'));
            String zipCode = KOR_IF_MetadataHelper.getString2Object(datas.get('zip_code'));
            String address = KOR_IF_MetadataHelper.getString2Object(datas.get('address'));
            String addressDetail = KOR_IF_MetadataHelper.getString2Object(datas.get('address_detail'));
            String mobileConsent = KOR_IF_MetadataHelper.getString2Object(datas.get('mobile_consent'));
            String emailConsent = KOR_IF_MetadataHelper.getString2Object(datas.get('email_consent'));
            String dmConsent = KOR_IF_MetadataHelper.getString2Object(datas.get('dm_consent'));
            String isSendingCopy = KOR_IF_MetadataHelper.getString2Object(datas.get('is_sending_copy'));
            String submissionType = KOR_IF_MetadataHelper.getString2Object(datas.get('submission_type'));
            String signupLocation = KOR_IF_MetadataHelper.getString2Object(datas.get('signup_location'));
            String campaignerName = KOR_IF_MetadataHelper.getString2Object(datas.get('campaigner_name'));
            String campaignerId = KOR_IF_MetadataHelper.getString2Object(datas.get('campaigner_id'));
            String signupDate = KOR_IF_MetadataHelper.getString2Object(datas.get('signup_date'));
            String signupRegion = KOR_IF_MetadataHelper.getString2Object(datas.get('signup_region'));
            String paymentMethod = KOR_IF_MetadataHelper.getString2Object(datas.get('payment_method'));
            String prefferdPaymentDate = KOR_IF_MetadataHelper.getString2Object(datas.get('prefferd_payment_date'));
            String amount = KOR_IF_MetadataHelper.getString2Object(datas.get('amount'));
            String paymentHolderPhone = KOR_IF_MetadataHelper.getString2Object(datas.get('payment_holder_phone'));
            String birthdate = KOR_IF_MetadataHelper.getString2Object(datas.get('birthdate'));
            String startDate = KOR_IF_MetadataHelper.getString2Object(datas.get('start_date'));
            String prefferdEndDate = KOR_IF_MetadataHelper.getString2Object(datas.get('prefferd_end_date'));
            String cardCompanyCode = KOR_IF_MetadataHelper.getString2Object(datas.get('card_company_code'));
            String cardNumber = KOR_IF_MetadataHelper.getString2Object(datas.get('card_number'));
            String expirationYearMonth = KOR_IF_MetadataHelper.getString2Object(datas.get('expiration_year_month'));
            String cardHolderName = KOR_IF_MetadataHelper.getString2Object(datas.get('card_holder_name'));
            String cardHolderBirthdate = KOR_IF_MetadataHelper.getString2Object(datas.get('card_holderbirthdate'));
            String bankCode = KOR_IF_MetadataHelper.getString2Object(datas.get('bank_code'));
            String accountHolderName = KOR_IF_MetadataHelper.getString2Object(datas.get('account_holder_name'));
            String transactionId = KOR_IF_MetadataHelper.getString2Object(datas.get('transaction_id'));
            String isProxyApplication = KOR_IF_MetadataHelper.getString2Object(datas.get('is_proxy_application'));
            String legalAsstRelation = KOR_IF_MetadataHelper.getString2Object(datas.get('legal_asst_relation'));
            String legalAsstPhone = KOR_IF_MetadataHelper.getString2Object(datas.get('legal_asst_phone'));
            String legalAsstName = KOR_IF_MetadataHelper.getString2Object(datas.get('legal_asst_name'));
            String serialNumber = KOR_IF_MetadataHelper.getString2Object(datas.get('serial_number'));
            String campaignChannel = KOR_IF_MetadataHelper.getString2Object(datas.get('campaign_channel'));
            String isRoadTrip = KOR_IF_MetadataHelper.getString2Object(datas.get('is_road_trip'));
            String territoryCode = KOR_IF_MetadataHelper.getString2Object(datas.get('territory_code'));
            String campaignCode = KOR_IF_MetadataHelper.getString2Object(datas.get('campaign_code'));
            String sponsorshipCode = KOR_IF_MetadataHelper.getString2Object(datas.get('sponsorship_code'));
            String description = KOR_IF_MetadataHelper.getString2Object(datas.get('description'));
            String isNotInstancePayment = KOR_IF_MetadataHelper.getString2Object(datas.get('is_not_instance_payment'));

            if(String.isBlank(donorType) || String.isBlank(donorName) || mobileConsent == null || emailConsent == null || dmConsent == null || isSendingCopy == null || 
               String.isBlank(submissionType) || String.isBlank(signupLocation) || String.isBlank(campaignerName) || String.isBlank(campaignerId) ||
               signupDate == null || String.isBlank(signupRegion) || String.isBlank(paymentMethod) || prefferdPaymentDate == null ||
               amount == null || startDate == null || String.isBlank(transactionId) || isProxyApplication == null || String.isBlank(serialNumber) ||
               String.isBlank(territoryCode) || String.isBlank(campaignCode) || String.isBlank(sponsorshipCode) || isNotInstancePayment == null) {
                throw new KOR_IF_BIZEXCEPTION('필수 파라미터가 누락되었습니다.');
            }

            // 2. insert KOR_Temp_Pledge__c
            KOR_Temp_Pledge__c  tempPledge = new KOR_Temp_Pledge__c();
            tempPledge.KOR_Donor_Type__c = donorType;
            tempPledge.KOR_Donor_Name__c = donorName;
            tempPledge.KOR_Resident_Registration_Number__c = donorRegistraionNo;
            tempPledge.KOR_Business_Registration_Number__c = donorBusinessRegistrationNo;
            tempPledge.KOR_Gender__c = gender;
            tempPledge.KOR_Home_Phone__c = homePhone;
            tempPledge.KOR_Mobile_Phone__c = mobilePhone;
            tempPledge.KOR_Email__c = email;
            tempPledge.KOR_Zip_Code__c = zipCode;
            tempPledge.KOR_Address__c = address;
            tempPledge.KOR_Address_Detail__c = addressDetail;
            tempPledge.KOR_Phone_Consent__c = Boolean.valueOf(mobileConsent);
            tempPledge.KOR_Email_Consent__c = Boolean.valueOf(emailConsent);
            tempPledge.KOR_Mail_Consent__c = Boolean.valueOf(dmConsent);
            tempPledge.KOR_Is_Sending_Copy__c = Boolean.valueOf(isSendingCopy);
            tempPledge.KOR_Submission_Type__c = submissionType;
            tempPledge.KOR_Signup_Location__c = signupLocation;
            tempPledge.KOR_Campaigner_Name__c = campaignerName;
            tempPledge.KOR_Campaigner_ID__c = campaignerId;
            tempPledge.KOR_Signup_Date__c = Date.valueOf(signupDate);
            tempPledge.KOR_Signup_Region__c = signupRegion;
            tempPledge.KOR_Payment_Method__c = paymentMethod;
            tempPledge.KOR_Preferred_Payment_Date__c = prefferdPaymentDate;
            tempPledge.KOR_Amount__c = amount;
            tempPledge.KOR_Holder_Mobile__c = paymentHolderPhone;
            tempPledge.KOR_Start_Date__c = Date.valueOf(startDate);
            tempPledge.KOR_Preferred_End_Date__c = Date.valueOf(prefferdEndDate);
            tempPledge.KOR_Bank_Account_Number_Card_Number__c = cardNumber;
            tempPledge.KOR_Expiration_Date__c = expirationYearMonth;
            tempPledge.KOR_Transaction_ID__c = transactionId;
            tempPledge.KOR_Proxy_Application__c = Boolean.valueOf(isProxyApplication);
            tempPledge.KOR_Relationship_With_Myself__c = legalAsstRelation;
            tempPledge.KOR_Asst_Phone__c = legalAsstPhone;
            tempPledge.KOR_Assistant__c = legalAsstName;
            tempPledge.KOR_Serial_Number__c = serialNumber;
            tempPledge.KOR_Campaign_Channel__c = campaignChannel;
            tempPledge.KOR_Is_Road_Trip__c = Boolean.valueOf(isRoadTrip);
            tempPledge.KOR_Territory_Code__c = territoryCode;
            tempPledge.KOR_Campaign__c = campaignCode;
            tempPledge.KOR_Sponsorship_Type__c = sponsorshipCode;
            tempPledge.KOR_Description__c = description;
            tempPledge.KOR_Is_Not_Instance_Payment__c = Boolean.valueOf(isNotInstancePayment);
            tempPledge.KOR_BirthdateBusiness_Registration_Num__c = !String.isBlank(birthdate) ? birthdate : (!String.isBlank(cardHolderBirthdate) ? cardHolderBirthdate : null);
            tempPledge.KOR_Bank_Card_Company_Name__c = !String.isBlank(cardCompanyCode) ? cardCompanyCode : bankCode;
            tempPledge.KOR_Account_Card_Holder_Name__c = !String.isBlank(cardHolderName) ? cardHolderName : accountHolderName;


            insert tempPledge;

            // 3. result mapping
            Map<String, Object> result = new Map<String, Object>{
                'serial_number' => tempPledge.KOR_Serial_Number__c,
                'temp_pledge_id' => tempPledge.id
            };

            rstList.add(result);

            rstMap.put('results', result);
            rstMap.put('resultCode', '00');
            rstMap.put('resultMessage', '성공');
        } catch (Exception e) {
            System.debug(e.getMessage());
            DataBase.rollback(sp);
            throw new UserDefineException('KOR_IF_F2F_001 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }
}