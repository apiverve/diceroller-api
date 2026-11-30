using System;
using System.Collections.Generic;
using System.Text;
using Newtonsoft.Json;

namespace APIVerve.API.DiceRoller
{
    /// <summary>
    /// Query options for the Dice Roller API
    /// </summary>
    public class DiceRollerQueryOptions
    {
        /// <summary>
        /// Dice notation in XdY format (e.g., 3d6, 2d20, default: 1d6); d20 means one die, d% means d100, spaces are ignored, an inline modifier like 3d6+5 is added to modifier, and a keep/drop suffix (kh, kl, dh, dl followed by a count, e.g. 4d6kh3 or 2d20kh1 for advantage) counts only the kept dice; several groups joined with + (e.g. 1d8+1d6 or 2d6+1d4+3) are rolled and summed
        /// </summary>
        [JsonProperty("dice")]
        public string Dice { get; set; }

        /// <summary>
        /// Modifier to add to the total (can be negative, -10000 to 10000)
        /// </summary>
        [JsonProperty("modifier")]
        public int? Modifier { get; set; }
    }
}
