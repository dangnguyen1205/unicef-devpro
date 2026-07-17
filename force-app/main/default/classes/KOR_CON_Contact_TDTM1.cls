/*
* ===============================================================
* File Name   : KOR_CON_Contact_TDTM1.cls
* Author      : Jieun.Lee
* Date        : 2025.05.08
* Description : 유니세프 한국위원회 전용 Contact 트리거 핸들러 (Only Before Action)
* Modification Log
* ===============================================================
* Ver     Date        Author          Modification
* ===============================================================
* 1.0     2025.05.08  Jieun.Lee       Create
* ===============================================================
*/

global class KOR_CON_Contact_TDTM1 extends npsp.TDTM_RunnableMutable {

    private List<Contact>    listNew {get;set;}
    private List<Contact>    listOld {get;set;}
    private Map<Id, Contact> mapNew  {get;set;}
    private Map<Id, Contact> mapOld  {get;set;}

    private Boolean isBeforeInsertActionPass = false;
    private Boolean isBeforeUpdateActionPass = false;
    private Boolean isBeforeDeleteActionPass = false;

    global override void run(List<SObject> listNew, List<SObject> listOld, npsp.TDTM_Runnable.Action triggerAction, Schema.DescribeSObjectResult objResult, npsp.TDTM_Runnable.DmlWrapper dmlWrapper) {

        // 변수 초기화
        this.listNew = (List<Contact>) listNew;
        this.listOld = (List<Contact>) listOld;

        if (listNew != null) {
            mapNew = new Map<Id, Contact>();
            mapNew.putAll(this.listNew);
        }

        if (listOld != null) {
            mapOld = new Map<Id, Contact>();
            mapOld.putAll(this.listOld);
        }

        // BEFORE INSERT Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeInsert) {
            // 필요 시 관련 로직 기재
            setDefaultValue();   // 필드 기본값 세팅

        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeUpdate) {
            // 필요 시 관련 로직 기재
            setDefaultValue();                      // 필드 기본값 세팅
            setRegistrationNumberUpdate();
        }
        // BEFORE UPDATE Action
        if (triggerAction == npsp.TDTM_Runnable.Action.BeforeDelete) {
            // 필요 시 관련 로직 기재
        }
    }

    // Insert 혹은 Update 시점에 필요 조건에 따라 각 필드의 기본 값을 세팅한다.
    private void setDefaultValue () {
        try {

            Contact oldContact;
            Boolean isInsert = (mapOld == null);

            for(Contact newContact : listNew) {

                oldContact = isInsert ? null : mapOld.get(newContact.Id);

                // 주민등록번호 입력값이 존재할 경우 + 후원자 구분 : IN(개인)
                if(String.isNotBlank(newContact.KOR_ResidentRegistrationNumber_Encrypted__c) && newContact.KOR_Donor_Type__c == 'IN'){
                    // 입력된 성별 값이 없으면 주민등록번호를 사용하여 생년월일 기본 값을 세팅한다.
                    if(newContact.Birthdate == null) {
                        newContact.Birthdate = getBirthdateByRegNo(newContact.KOR_ResidentRegistrationNumber_Encrypted__c);
                    }
                    // 입력된 성별 값이 없으면 주민등록번호를 사용하여 성별 기본 값을 세팅한다.
                    if(newContact.sescore__Gender__c == null) {
                        newContact.sescore__Gender__c = getGenderByRegNo(newContact.KOR_ResidentRegistrationNumber_Encrypted__c);
                    }
                }
            }
        } catch (Exception e) {
            system.debug('Contact setDefaultValue error\n' + e.getStackTraceString());
        }
    }

    // 후원자의 주민등록번호로 생년월일 계산한다.
    private static Date getBirthdateByRegNo (String regNo) {
        Date resultBirthdate;
        regNo = regNo.replace('-', '');

        Integer regNoLength = regNo.length();

        switch on regNoLength {
            when 6 {
                resultBirthdate = getBirthdayByFirstRegNo(regNo);
            }
            when 13 {
                resultBirthdate = getBirthdayByWholeRegNo(regNo.substring(0, 6), regNo.substring(6, 13));
            }
        }
        return resultBirthdate;
    }

    // 주민등록번호 전체로 생년월일 계산한다.
    private static Date getBirthdayByWholeRegNo (String regNoFirst, String regNoLast){
        String regNoYear  = regNoFirst.substring(0, 2); // 출생연도 (마지막 2자리)
        String regNoMonth = regNoFirst.substring(2, 4); // 출생월
        String regNoday   = regNoFirst.substring(4, 6); // 출생일
        String condition  = regNoLast.substring(0, 1);  // 주민등록번호 뒷자리 첫번째 숫자 (ex:111111-'2'222222)
        // 결과값 변수
        String result;
        // 주민등록번호 뒷자리 첫번째 숫자로 출생연대를 계산하여 생년월일로 반환한다.
        switch on condition {
            // 1900년대 출생 내국인 (1, 2)
            // 1900년대 출생 내국인 (5, 6)
            when '1', '2', '5', '6' {
                result = ('19' + regNoYear + '-' + regNoMonth + '-' + regNoday);
            }
            // 2000년대 출생 내국인 (3, 4)
            // 2000년대 출생 내국인 (7, 8)
            when '3', '4','7', '8' {
                result =  ('20' + regNoYear + '-' + regNoMonth + '-' + regNoday);
            }
        }

        return Date.valueOf(result);
    }

    // 주민등록번호 앞자리로 생년월일 산출한다.
    private static Date getBirthdayByFirstRegNo (String regNoFirst) {

        String regNoYear  = regNoFirst.substring(0, 2); // 출생연도 (마지막 2자리)
        String regNoMonth = regNoFirst.substring(2, 4); // 출생월
        String regNoday   = regNoFirst.substring(4, 6); // 출생일

        Date   currentDate = System.today(); // 현 시점 연월일
        String currentYear = String.valueOf(currentDate.year()).substring(2, 4); // 현 시점 연도

        // 출생연도에 연대를 추가하여 4자리 전체 연도로 재정의한다.
        String refineYear = (regNoYear <= currentYear) ? ('20' + regNoYear) : ('19' + regNoYear);

        Date compareDate = Date.valueOf(refineYear + '-' + regNoMonth + '-' + regNoday);

        if(currentDate < compareDate){
            refineYear = ('19' + regNoYear); // 1900년대로 세팅
        }

        return Date.valueOf(refineYear + '-' + regNoMonth + '-' + regNoday);
    }

    // 주민등록번호 뒷자리 첫번째 숫자를 통해 성별 값을 산출한다.
    private static String getGenderByRegNo (String regNo) {
        if(regNo.length() <= 6) {
            return null;
        }

        String resultGender;
        String condition = regNo.replace('-', '').substring(6, 7);

        system.debug('condition : ' + condition);
        // 주민등록번호 뒷자리 첫번째 숫자로 성별 계산한다. (ex:111111-'2'222222)
        switch on condition {
            // 1900, 2000년대 출생한 내/외국인 남성
            when '1', '3', '5', '7' {
                resultGender = 'Male';
            }
            // 1900, 2000년대 출생한 내/외국인 여성
            when '2', '4', '6', '8' {
                resultGender = 'Female';
            }
        }
        return resultGender;
    }

    // 사업자등록번호 진위 여부 확인
    // KOR_Donor_Type__c == 'Company'
    // KOR_Resident_Registration_Number__c 가 old != new 인 경우
    private void setRegistrationNumberUpdate () {
        Set<Id> setContactIds = new Set<Id>();

        for (Contact newContact : listNew) {
            Contact oldContact = null;
            // Update인 경우에만 oldContact 사용
            if (!Trigger.isInsert && mapOld != null) {
                oldContact = mapOld.get(newContact.Id);
            }

            // 사업자등록번호 변경된 경우(old != new)
            // 업데이트 할 때 - 이전 사업자번호와 이후가 다를 때
            // 후원자 유형 조건 삭제 25.08.18 박호연
            if (oldContact != null && newContact.KOR_Business_Number__c != oldContact.KOR_Business_Number__c) {
                System.debug('업데이트 : 검증 대상 사업자등록번호 변경 감지');
                setContactIds.add(newContact.Id);
            }
        }
        // 번호 변경 시 Queueable 호출
        if (!setContactIds.isEmpty()) {
            System.enqueueJob(new KOR_CON_BusinessNumValidate_Qu(setContactIds));
        }
    }
}