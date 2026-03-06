struct PromptFactory {
    static func mcqPrompt(text: String) -> String {
        """
        Output ONLY valid JSON.

        {
          "mcq_pool": [
            {
              "question": "",
              "options": ["", "", "", ""],
              "correct": ""
            }
          ]
        }

        RULES:
        - Create max 5 MCQs
        - Only from text below

        TEXT:
        \(text)
        """
    }

    static func trueFalsePrompt(text: String) -> String {
        """
        Output ONLY valid JSON.

        {
          "true_false_pool": [
            { "statement": "", "is_true": true }
          ]
        }

        RULES:
        - Create max 5 T/F
        - Only from text below

        TEXT:
        \(text)
        """
    }
}
