const Datatable = class {

    columns;
    records;
    fieldSetMembers;
    domain;

    constructor(params) {
        this.fieldSetMembers = params.fieldSetMembers;
        this.domain = params.domain;

        this.createColumns();
    }

    createColumns() {
        const cols = [];
        this.fieldSetMembers.forEach(fsm => {
            cols.push(this.createColumn(fsm));
        });

        this.columns = cols;
    }

    createColumn(fsm) {
        let col;

        // relation ship types (url from Aepx):
        //                          urlLabel                urlValue
        // 1. OwnerId               OwnerName               OwnerId_Url
        // 2. Name                  Name                    Name_Url
        // 3. Account.OwnerId       AccountOwnerName        AccountOwnerId_Url
        // 4. Account.Name          AccountName             AccountName_Url
        // 5. Account.Website       AccountWebsite          AccountWebsite_Url
        // 6. Website               Website                 Website_Url
        if (fsm.columnType === 'url' || fsm.isNameField) {
            let urlLabel = fsm.queryField.replaceAll('.', '');
            let urlValue = fsm.fieldPath.replaceAll('.', '') + '_Url';
            // let urlValue = fsm.relationshipName? fsm.fieldPath.replaceAll('.', '') + '_Url' : fsm.isNameField? fsm.fieldPath + '_Url' : fsm.fieldPath; // Object field type 'url'

            col = {
                type: 'url',
                fieldName: urlValue,
                label: fsm.label,
                typeAttributes: {
                    label: { fieldName: urlLabel },
                    tooltip: { fieldName: urlLabel },
                    target: '_self'
                }
            };
        } else {
            col = {
                type: fsm.columnType,
                fieldName: fsm.fieldPath.replaceAll('.', ''),
                label: fsm.label,
                typeAttributes: fsm.typeAttributes,
            };
        }

        col.sortable = fsm.isSortable;
        return col;
    }

    refineRecords(recordData) {
        this.fieldSetMembers.forEach(fsm => {

            // relation ship types (url from Aepx):
            //                          urlLabel                urlValue
            // 1. OwnerId               OwnerName               OwnerId_Url
            // 2. Name                  Name                    Name_Url
            // 3. Account.OwnerId       AccountOwnerName        AccountOwnerId_Url
            // 4. Account.Name          AccountName             AccountName_Url
            // 5. Account.Website       AccountWebsite          AccountWebsite_Url???
            // 6. Website               Website                 Website
            if (fsm.columnType === 'url') {
                var urlLabel = fsm.queryField.replaceAll('.', '');
                let urlValue = fsm.fieldPath.replaceAll('.', '') + '_Url';

                recordData.forEach(record => {
                    var relatedRecord;

                    if (fsm.relationshipName) {
                        // Account.Owner (Account.Owner.Name)
                        if (fsm.relationshipName.includes('.')) {
                            relatedRecord = record[fsm.relationshipName.split('.')[0]]?.[fsm.relationshipName.split('.')[1]];

                        // Account (Account.Website)
                        } else {
                            relatedRecord = record[fsm.relationshipName];
                        }

                        if (relatedRecord) {
                            record[urlLabel] = relatedRecord[fsm.referenceNameField];
                            record[urlValue] = fsm.type === 'URL'? record[urlLabel] : this.domain + relatedRecord.Id;
                        }

                    // if the apex field is type of 'URL'
                    } else if (fsm.type === 'URL') {
                        record[urlValue] = record[urlLabel];
                    }
                });

            //set a link in the 'Name' field type
            } else if (fsm.isNameField && !fsm.relationshipName) {
                let urlValue = fsm.fieldPath + '_Url';

                recordData.forEach(record => {
                    record[urlValue] = this.domain + record.Id;
                });
            } else if (fsm.fieldPath.includes('.')) {
                var fieldValLabel = fsm.fieldPath.replaceAll('.', '');

                recordData.forEach(record => {
                    var relatedRecord = record[fsm.relationshipName];

                    if (relatedRecord) {
                        record[fieldValLabel] = relatedRecord[fsm.referenceNameField];
                    }
                });

            }
            // covert Apex Percent type to lwc percent column type
            // } else if (fsm.columnType === 'percent') {
            //     recordData.forEach(record => {
            //         if (record[fsm.fieldPath]) {
            //             record[fsm.fieldPath] = record[fsm.fieldPath] / 100;
            //         }
            //     });
            // }

        });

        this.records = recordData;
    }

}

export function generateDatatable(params) {
    return new Datatable(params);
}