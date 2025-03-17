import Foundation
import NaturalLanguage

class PromptGrammarChecker {
    
    // Check and fix common grammar issues in prompts
    static func checkAndFixGrammar(prompt: String) -> String {
        // Split into sentences for processing
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = prompt
        
        var fixedSentences: [String] = []
        
        tokenizer.enumerateTokens(in: prompt.startIndex..<prompt.endIndex) { sentenceRange, _ in
            let sentence = String(prompt[sentenceRange])
            let fixedSentence = fixSentence(sentence)
            fixedSentences.append(fixedSentence)
            return true
        }
        
        // Join sentences with the proper spacing
        return fixedSentences.joined()
    }
    
    private static func fixSentence(_ sentence: String) -> String {
        // Create linguistic tagger for detailed analysis
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .lemma])
        tagger.string = sentence
        
        // Preserve hyphenated words first
        let preservedSentence = preserveHyphenatedWords(sentence)
        tagger.string = preservedSentence
        
        // Get all tokens with part of speech
        var tokens: [(String, String)] = []
        tagger.enumerateTags(in: preservedSentence.startIndex..<preservedSentence.endIndex, 
                            unit: .word, 
                            scheme: .lexicalClass) { tag, tokenRange in
            if let tag = tag {
                let token = String(preservedSentence[tokenRange])
                tokens.append((token, tag.rawValue))
            }
            return true
        }
        
        // Fix double determiners ("A The")
        var fixedTokens = fixDoubleArticles(tokens)
        
        // Fix issues with adjacent prepositions
        fixedTokens = fixAdjacentPrepositions(fixedTokens)
        
        // Fix repeated words ("the the")
        fixedTokens = fixRepeatedWords(fixedTokens)
        
        // Fix incorrect article usage (a/an)
        fixedTokens = fixArticleUsage(fixedTokens)
        
        // Only fix "missing" verbs if it's clear there should be one
        // This is too aggressive and causes more problems than it solves
        // fixedTokens = fixMissingVerbs(fixedTokens)
        
        // Convert fixed tokens back to a string
        let result = fixedTokens.map { $0.0 }.joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Fix capitalization and punctuation
        return fixCapitalizationAndPunctuation(result)
    }
    
    // Preserve hyphenated words by replacing them with a special token
    private static func preserveHyphenatedWords(_ sentence: String) -> String {
        // No need to modify this function for now
        // Just returning the original sentence is fine since we're not actually
        // applying any transformations to hyphenated words
        return sentence
    }
    
    // Fix double articles/determiners like "A The"
    private static func fixDoubleArticles(_ tokens: [(String, String)]) -> [(String, String)] {
        var result: [(String, String)] = []
        var i = 0
        
        while i < tokens.count - 1 {
            let current = tokens[i]
            let next = tokens[i+1]
            
            // Check if we have two consecutive determiners
            if current.1 == "Determiner" && next.1 == "Determiner" {
                // Skip the first determiner, keep the second
                result.append(next)
                i += 2
            } else {
                result.append(current)
                i += 1
            }
        }
        
        // Add the last token if we didn't process it
        if i < tokens.count {
            result.append(tokens[i])
        }
        
        return result
    }
    
    // Fix repeated words like "the the"
    private static func fixRepeatedWords(_ tokens: [(String, String)]) -> [(String, String)] {
        var result: [(String, String)] = []
        var i = 0
        
        while i < tokens.count - 1 {
            let current = tokens[i]
            let next = tokens[i+1]
            
            // Check if we have the same word repeated
            if current.0.lowercased() == next.0.lowercased() {
                // Skip the repetition
                result.append(current)
                i += 2
            } else {
                result.append(current)
                i += 1
            }
        }
        
        // Add the last token if we didn't process it
        if i < tokens.count {
            result.append(tokens[i])
        }
        
        return result
    }
    
    // Fix adjacent prepositions like "in on"
    private static func fixAdjacentPrepositions(_ tokens: [(String, String)]) -> [(String, String)] {
        var result: [(String, String)] = []
        var i = 0
        
        while i < tokens.count - 1 {
            let current = tokens[i]
            let next = tokens[i+1]
            
            // Check if we have two consecutive prepositions
            if current.1 == "Preposition" && next.1 == "Preposition" {
                // Keep the second preposition (usually more specific)
                result.append(next)
                i += 2
            } else {
                result.append(current)
                i += 1
            }
        }
        
        // Add the last token if we didn't process it
        if i < tokens.count {
            result.append(tokens[i])
        }
        
        return result
    }
    
    // Fix article usage (a vs. an)
    private static func fixArticleUsage(_ tokens: [(String, String)]) -> [(String, String)] {
        var result: [(String, String)] = []
        
        for i in 0..<tokens.count {
            let current = tokens[i]
            
            // Check if this is an article
            if current.0.lowercased() == "a" || current.0.lowercased() == "an" {
                // If there's a next word, check if we need to change the article
                if i < tokens.count - 1 {
                    let nextToken = tokens[i+1]
                    let nextWord = nextToken.0
                    
                    if startsWithVowelSound(nextWord) {
                        // Should use "an"
                        result.append(("an", current.1))
                    } else {
                        // Should use "a"
                        result.append(("a", current.1))
                    }
                } else {
                    result.append(current)
                }
            } else {
                result.append(current)
            }
        }
        
        return result
    }
    
    // Check if a word starts with a vowel sound (improved)
    private static func startsWithVowelSound(_ word: String) -> Bool {
        guard let firstChar = word.lowercased().first else { return false }
        
        // Basic check for vowels
        let vowels: [Character] = ["a", "e", "i", "o", "u"]
        
        // Special case for words that start with 'h' where the 'h' is silent
        let silentHWords = ["hour", "honor", "honest", "heir"]
        
        // Words beginning with 'u' but pronounced with 'y' sound
        let uExceptions = ["university", "union", "unique", "unicorn", "uranium", "useful", "uniform", "unity", "usage"]
        
        if vowels.contains(firstChar) {
            // Exception for 'u' words pronounced with 'y' sound
            if firstChar == "u" && uExceptions.contains(where: { word.lowercased().hasPrefix($0) }) {
                return false  // Should use 'a' not 'an'
            }
            return true
        } else if firstChar == "h" {
            return silentHWords.contains(where: { word.lowercased().hasPrefix($0) })
        }
        
        return false
    }
    
    // Fix basic capitalization and punctuation
    private static func fixCapitalizationAndPunctuation(_ sentence: String) -> String {
        var result = sentence
        
        // Capitalize first letter
        if let firstChar = result.first {
            result = String(firstChar).uppercased() + result.dropFirst()
        }
        
        // Ensure sentence ends with a punctuation
        let lastChar = result.last
        let endPunctuation: [Character] = [".", "!", "?"]
        
        if lastChar == nil || !endPunctuation.contains(lastChar!) {
            result += "."
        }
        
        return result
    }
}

// Extension to enable testing of grammar checker
extension PromptGrammarChecker {
    // Compare raw and fixed prompts to see what changed
    static func testGrammarFix(rawPrompt: String) -> (raw: String, fixed: String, changed: Bool) {
        let fixedPrompt = checkAndFixGrammar(prompt: rawPrompt)
        return (rawPrompt, fixedPrompt, rawPrompt != fixedPrompt)
    }
} 
