import LightningDatatable from "lightning/datatable";
import badge from "./templates/badge.html";

export default class Kor_announcementCustomTypeDatatable extends LightningDatatable {
    static customTypes = {
        badge: {
            template: badge,
            standardCellLayout: true,
            typeAttributes: [],
        },
    };
}