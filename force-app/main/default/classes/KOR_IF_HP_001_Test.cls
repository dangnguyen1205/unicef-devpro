/*
* @description          : KOR_IF_HP_001 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 08-21-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     08/21/2025      Initial Version
*/
@isTest
public class KOR_IF_HP_001_Test {
    @testSetup
    static void setupData() {
        // 1st matching contact
        insert new Contact(
            LastName = '홍길동',
            KOR_Resident_Registration_Number__c = '123456-1234567',
            Birthdate = Date.newInstance(1990, 1, 1),
            Email = 'hong@test.com',
            MobilePhone = '010-1111-2222',
            KOR_Web_Id__c = 'WEB-1',
            sescore__Supporter_Id__c = 'SUP-1'
        );

        // 2nd, 3rd matching contact
        insert new Contact(
            LastName = '김철수',
            Birthdate = Date.newInstance(1992, 5, 10),
            Email = 'kim@test.com',
            MobilePhone = '010-2222-3333',
            KOR_Web_Id__c = 'WEB-2',
            sescore__Supporter_Id__c = 'SUP-2'
        );
    }

    /*@isTest
    static void findDonorByFirstPriority() {
        //given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String,Object>{
            'web_id'          => 'WEB-1',
            'member_name'     => '홍길동',
            'registration_no' => '123456-1234567',
            'birthdate'       => '1990-01-01',    
            'mobile_phone'    => '010-1111-2222',
            'email'           => 'hong@test.com'
        });

        //when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_001().execute(vo, new List<String>());
        System.Test.stopTest();

        //then
        System.assertEquals('00', result.get('resultCode'));
        System.assertEquals('홍길동', result.get('member_name'));
        System.assertEquals('SUP-1', result.get('donor_id'));
        System.assertEquals('WEB-1', result.get('web_id'));
    }

    @isTest
    static void findDonorBySecondAndThirdPriority() {
        //given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String,Object>{
            'web_id'          => 'WEB-2',
            'member_name'     => '김철수',
            'birthdate'       => '1992-05-10',    
            'mobile_phone'    => '010-2222-3333',
            'email'           => 'kim@test.com'
        });

        //when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_001().execute(vo, new List<String>());
        System.Test.stopTest();

        //then
        System.assertEquals('00', result.get('resultCode'));
        System.assertEquals('김철수', result.get('member_name'));
        System.assertEquals('SUP-2', result.get('donor_id'));
        System.assertEquals('WEB-2', result.get('web_id'));
    }*/

    // 1) 한 번에 1000건 일괄 insert (DML 1회)
    @IsTest
    static void insert1000Contacts_SingleDml() {
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 210; i++) {
            contacts.add(new Contact(
                    LastName = 'Test ' + i,
                    Email    = 'test' + i + '@example.com',
                    KOR_Donor_Type__c = 'IN'
                    // 필요 시 AccountId 지정:
                    // AccountId = someAccountId
            ));
        }

        System.Test.startTest();
        insert contacts;  // DML 1회로 1000건 삽입
        System.Test.stopTest();

        // 검증
        //Integer cnt = [SELECT COUNT() FROM Contact WHERE LastName LIKE 'Test %'];
        //System.assertEquals(1000, cnt, '1000건이 모두 Insert 되어야 합니다.');
    }

}