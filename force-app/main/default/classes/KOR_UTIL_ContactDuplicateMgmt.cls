public without sharing class KOR_UTIL_ContactDuplicateMgmt {
   
    // 후원자 매칭 기준 우선 순위
    // 1. 이름+주민번호
    // 2. 이름+생년월일+이메일
    // 3. 이름+생년월일+휴대폰번호
    public static List<DonorWrapper> doMatchContact(List<DonorWrapper> listTargets) { // 추후 임시신청 정보 등 Contact이 아닌 다른 데이터 형시긍로 인입될 예정
        List<String> listName  = new List<String>();
        List<String> listRegNo = new List<String>();
        List<String> listEmail = new List<String>();
        List<String> listMobilePhone = new List<String>();

        for(DonorWrapper donor : listTargets) {
            if(String.isNotBlank(donor.donorRegNo)) {
                listRegNo.add(donor.donorRegNo);
            }
            if(donor.donorBirthDate != null) {
                // 생년월일이 있는 경우에만 중복 여부를 판단할 수 있으므로 해당 필드 값이 존재할 경우에만 처리한다.
                if(String.isNotBlank(donor.donorEmail)) {
                    listEmail.add(donor.donorEmail);
                }
                if(String.isNotBlank(donor.donorMobilePhone)) {
                    listMobilePhone.add(donor.donorMobilePhone);
                }
            }
            listName.add(donor.donorName);
        }

        Map<String, List<Contact>> mapMatchedContact = getDuplicateContactMap(listName, listRegNo, listEmail, listMobilePhone);
        String keyMatchDonor = '';
        String strBirthDate  = '';

        for(DonorWrapper donor : listTargets) {
            // 주민등록번호로 후원자 매칭을 시도한다.
            if(String.isNotBlank(donor.donorRegNo)) {
                keyMatchDonor = donor.donorName + '_' + donor.donorRegNo;
                // 매칭되는 후원자가 존재할 경우
                if(mapMatchedContact.get(keyMatchDonor) != null && mapMatchedContact.get(keyMatchDonor).size() == 1){
                    donor.matchedContactId = mapMatchedContact.get(keyMatchDonor)[0].Id;
                }
            }
            // 주민등록번호로 후원자 매칭이 실패했으나
            // 해당 후원자 정보에 생년월일 필드 값이 존재할 경우, 이메일 & 핸드폰번호로 매칭을 시도한다.
            if(donor.matchedContactId == null && donor.donorBirthDate != null){
                // 생년월일을 yyyyMMdd 형태의 String 변수값으로 가공
                strBirthDate = String.valueOf(donor.donorBirthDate.year()) 
                             + String.valueOf(donor.donorBirthDate.month()).leftPad(2, '0')
                             + String.valueOf(donor.donorBirthDate.day()).leftPad(2, '0');
                
                // 생년월일 & 이메일로 후원자 매칭을 시도한다.
                if(String.isNotBlank(donor.donorEmail)) {
                    // 매칭 키 format : {후원자명}_{생년월일}_{이메일}
                    keyMatchDonor = donor.donorName + '_' + strBirthDate + '_' + donor.donorEmail;
                    if(mapMatchedContact.get(keyMatchDonor) != null && mapMatchedContact.get(keyMatchDonor).size() == 1){
                        donor.matchedContactId = mapMatchedContact.get(keyMatchDonor)[0].Id;
                    }
                }
                // 생년월일 & 휴대폰번호로 후원자 매칭을 시도한다.
                if(donor.matchedContactId == null && String.isNotBlank(donor.donorMobilePhone)) {
                    // 매칭 키 format : {후원자명}_{생년월일}_{휴대폰번호}
                    keyMatchDonor = donor.donorName + '_' + strBirthDate + '_' + (donor.donorMobilePhone);
                    if(mapMatchedContact.get(keyMatchDonor) != null && mapMatchedContact.get(keyMatchDonor).size() == 1){
                        donor.matchedContactId = mapMatchedContact.get(keyMatchDonor)[0].Id;
                    }
                }
            }
            keyMatchDonor = '';
        }

        return listTargets;
    }  

    public static Map<String, List<Contact>> getDuplicateContactMap(List<String> listName, List<String> listRegNo, List<String> listEmail, List<String> listMobilePhone){
        Map<String, List<Contact>> mapMatchedContact = new Map<String, List<Contact>>();
        List<Contact> listTempContact = new List<Contact>();

        List<Contact> listMatchedContact = new List<Contact>();
        listMatchedContact = [
                SELECT Id, LastName, Email, KOR_Resident_Registration_Number__c, MobilePhone, Birthdate, KOR_ResidentRegistrationNumber_Encrypted__c //25.08.14 박호연, 암호화된 주민등록번호 필드 추가
                FROM   Contact
                WHERE  LastName IN : listName 
//                AND    (
//                       (KOR_ResidentRegistrationNumber_Encrypted__c IN : listRegNo)
//                    OR (Birthdate != null AND (Email IN :listEmail OR MobilePhone IN :listMobilePhone))
//                )
//                ORDER BY LastName, KOR_ResidentRegistrationNumber_Encrypted__c, Birthdate, Email, MobilePhone, CreatedDate ASC
                AND (
                        Birthdate != null AND (Email IN :listEmail OR MobilePhone IN :listMobilePhone)
                        // 25.08.14 박호연, 주민번호 조건 삭제
                )
                ORDER BY LastName, Birthdate, Email, MobilePhone, CreatedDate ASC
        ];
        
        if(listMatchedContact.isEmpty()) {
            return mapMatchedContact; 
        }

        String keyMacthDonor = '';
        String strBirthDate  = '';

        for(Contact targetContact : listMatchedContact) {
            // 주민등록 번호가 존재할 경우 해당 키 값으로 매칭된 Contact 정보를 세팅한다.
            //25.08.14 박호연 암호화된 주민등록번호 필드로 변경
            if(String.isNotBlank(targetContact.KOR_ResidentRegistrationNumber_Encrypted__c)) {
                keyMacthDonor = targetContact.LastName + '_' + targetContact.KOR_ResidentRegistrationNumber_Encrypted__c;
                
                listTempContact = mapMatchedContact.get(keyMacthDonor) != null ? mapMatchedContact.get(keyMacthDonor) : new List<Contact>{};
                listTempContact.add(targetContact);
                
                mapMatchedContact.put(keyMacthDonor, listTempContact);
            }
            if(targetContact.Birthdate != null){
                strBirthDate = String.valueOf(targetContact.Birthdate.year()) 
                             + String.valueOf(targetContact.Birthdate.month()).leftPad(2, '0')
                             + String.valueOf(targetContact.Birthdate.day()).leftPad(2, '0');

                if(String.isNotBlank(targetContact.Email)) {
                    // 매칭 키 format : {후원자명}_{생년월일}_{이메일}
                    keyMacthDonor = targetContact.LastName + '_' + strBirthDate + '_' + targetContact.Email;
                
                    listTempContact = mapMatchedContact.get(keyMacthDonor) != null ? mapMatchedContact.get(keyMacthDonor) : new List<Contact>{};
                    listTempContact.add(targetContact);
                
                    mapMatchedContact.put(keyMacthDonor, listTempContact);

                }
                if(String.isNotBlank(targetContact.MobilePhone)) {
                    // 매칭 키 format : {후원자명}_{생년월일}_{모바일(※ '-' 제거)}
                    keyMacthDonor = targetContact.LastName + '_' + strBirthDate + '_' + (targetContact.MobilePhone);
                
                    listTempContact = mapMatchedContact.get(keyMacthDonor) != null ? mapMatchedContact.get(keyMacthDonor) : new List<Contact>{};
                    listTempContact.add(targetContact);
                
                    mapMatchedContact.put(keyMacthDonor, listTempContact);
                }
            }
        
            keyMacthDonor = '';
        }

        return mapMatchedContact;
    }

    public class DonorWrapper {
        public DonorWrapper() {}
        public String  donorName;
        public String  donorRegNo;
        public String  donorEmail;
        public Date    donorBirthDate;
        public String  donorMobilePhone;
        public Id      matchedContactId;
        public Boolean isMatched;
        public Boolean isMultiContactExist;
        public String  matchedReason;
    }
}