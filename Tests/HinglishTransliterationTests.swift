enum HinglishTransliterationTests {
    static func run() {
        TestSupport.expectEqual(
            HinglishTransliteration.romanize("कल हमारी meeting है."),
            "Kal hamari meeting hai."
        )
        TestSupport.expectEqual(
            HinglishTransliteration.romanize("Send the PDF. क्या हम ३ बजे मिलें? OK!"),
            "Send the PDF. Kya ham 3 baje milen? OK!"
        )
        TestSupport.expectEqual(
            HinglishTransliteration.romanize("आज हमें यह करना है। मैं तैयार हूँ।"),
            "Aaj hamen yeh karna hai. Main taiyar hoon."
        )
        TestSupport.expectEqual(
            HinglishTransliteration.romanize("English text: résumé, SwiftUI, and 3.14."),
            "English text: résumé, SwiftUI, and 3.14."
        )
        TestSupport.expectEqual(HinglishTransliteration.romanize(""), "")
    }
}
